import { Router, type NextFunction, type Request, type Response } from 'express';
import multer from 'multer';
import { randomUUID } from 'node:crypto';
import { getSupabase } from '../config/supabase';
import { z } from 'zod';
import { AttendanceStatus, LeaveCategory } from '@prisma/client';
import { prisma } from '../config/prisma';
import { authenticateJWT, requireRole } from '../middleware/auth';
import { AppError } from '../middleware/errorHandler';
import { sendSuccess } from '../utils/apiResponse';
import { cosineSimilarity, countWeekdays, monthRange, parseTimeToMinutes, validateGpsAndMock } from '../utils/business';

const router = Router();
router.use(authenticateJWT, requireRole('KARYAWAN'));

const attendanceSchema = z.object({
  latitude: z.number(),
  longitude: z.number(),
  is_mock_location: z.boolean(),
  face_embedding: z.array(z.number()).optional(),
});

const faceEnrollSchema = z.object({
  face_embedding: z.array(z.number().finite()).min(16, 'Vektor wajah tidak lengkap.').max(2048, 'Vektor wajah terlalu panjang.'),
});

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_request, file, callback) => {
    const allowed = ['application/pdf', 'image/jpeg', 'image/png'];
    if (!allowed.includes(file.mimetype)) {
      throw new AppError(422, 'Lampiran harus PDF, JPG, atau PNG.', 'INVALID_ATTACHMENT');
    }
    callback(null, true);
  },
});

const ATTACHMENT_BUCKET = process.env.SUPABASE_ATTACHMENT_BUCKET ?? 'leave-attachments';

async function uploadAttachment(file: Express.Multer.File): Promise<string> {
  const ext = file.originalname.split('.').pop() ?? 'bin';
  const objectPath = `${randomUUID()}.${ext}`;
  const { error } = await getSupabase().storage
    .from(ATTACHMENT_BUCKET)
    .upload(objectPath, file.buffer, { contentType: file.mimetype, upsert: false });
  if (error) {
    throw new AppError(500, 'Gagal mengunggah lampiran.', 'ATTACHMENT_UPLOAD_FAILED');
  }
  const { data } = getSupabase().storage.from(ATTACHMENT_BUCKET).getPublicUrl(objectPath);
  return data.publicUrl;
}

router.get('/dashboard', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: request.user!.id },
      include: { shift: true, officeLocation: true },
    });
    if (!user) throw new AppError(404, 'Profil karyawan tidak ditemukan.', 'USER_NOT_FOUND');

    const now = new Date();
    const attendanceDate = new Date(now);
    attendanceDate.setHours(0, 0, 0, 0);
    const todayAttendance = await prisma.attendance.findUnique({
      where: { userId_attendanceDate: { userId: user.id, attendanceDate } },
    });

    let presenceStatus = 'BELUM_MASUK';
    if (todayAttendance?.checkInAt && todayAttendance.checkOutAt) presenceStatus = 'SUDAH_PULANG';
    else if (todayAttendance?.checkInAt) presenceStatus = 'SEDANG_BEKERJA';

    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1);
    const nextMonth = new Date(now.getFullYear(), now.getMonth() + 1, 1);
    const monthAttendances = await prisma.attendance.findMany({
      where: { userId: user.id, attendanceDate: { gte: monthStart, lt: nextMonth } },
    });

    return sendSuccess(response, 'Dashboard karyawan berhasil diambil.', {
      presenceStatus,
      checkInAt: todayAttendance?.checkInAt ?? null,
      checkOutAt: todayAttendance?.checkOutAt ?? null,
      monthlySummary: {
        hadir: monthAttendances.filter((item) => item.status === AttendanceStatus.ON_TIME).length,
        terlambat: monthAttendances.filter((item) => item.status === AttendanceStatus.LATE).length,
        izinCuti: monthAttendances.filter((item) => item.status === AttendanceStatus.LEAVE).length,
      },
      schedule: user.shift ? {
        name: user.shift.name,
        startTime: user.shift.startTime,
        endTime: user.shift.endTime,
        lateToleranceMinutes: user.shift.lateToleranceMinutes,
      } : null,
      officeLocation: user.officeLocation,
      profile: {
        fullName: user.fullName,
        employeeCode: user.employeeCode,
        faceRegistered: user.faceEmbedding != null,
        faceEnrolledAt: user.faceEnrolledAt,
        annualLeaveQuota: user.annualLeaveQuota,
      },
    });
  } catch (error) { next(error); }
});

router.post('/face-enroll', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = faceEnrollSchema.parse(request.body);
    const updatedUser = await prisma.user.update({
      where: { id: request.user!.id },
      data: { faceEmbedding: payload.face_embedding, faceEnrolledAt: new Date() },
      select: { faceEmbedding: true, faceEnrolledAt: true },
    });
    return sendSuccess(response, 'Pendaftaran wajah berhasil disimpan.', {
      faceRegistered: updatedUser.faceEmbedding != null,
      faceEnrolledAt: updatedUser.faceEnrolledAt,
    }, 201);
  } catch (error) { next(error); }
});

async function processAttendance(request: Request, response: Response, next: NextFunction, action: 'check-in' | 'check-out') {
  try {
    const payload = attendanceSchema.parse(request.body);
    const user = await prisma.user.findUnique({
      where: { id: request.user!.id },
      include: { shift: true, officeLocation: true },
    });
    if (!user) throw new AppError(404, 'Profil karyawan tidak ditemukan.', 'USER_NOT_FOUND');
    if (!user.officeLocation) throw new AppError(422, 'Lokasi kantor karyawan belum dikonfigurasi.', 'OFFICE_LOCATION_NOT_CONFIGURED');

    validateGpsAndMock(payload.is_mock_location, payload.latitude, payload.longitude, user.officeLocation);

    const faceVerifyMode = process.env.FACE_VERIFY_MODE ?? 'strict';
    let faceScore = payload.face_embedding ? 1 : 0;
    if (faceVerifyMode === 'strict') {
      if (!user.faceEmbedding) throw new AppError(422, 'Pendaftaran wajah belum dilakukan.', 'FACE_NOT_ENROLLED');
      if (!payload.face_embedding) throw new AppError(422, 'Embedding wajah diperlukan.', 'FACE_MISMATCH');
      faceScore = cosineSimilarity(payload.face_embedding, user.faceEmbedding as number[]);
      if (faceScore < 0.75) throw new AppError(401, 'Wajah tidak cocok dengan profil karyawan.', 'FACE_MISMATCH');
    }

    const now = new Date();
    const attendanceDate = new Date(now);
    attendanceDate.setHours(0, 0, 0, 0);

    if (action === 'check-in') {
      const existing = await prisma.attendance.findUnique({ where: { userId_attendanceDate: { userId: user.id, attendanceDate } } });
      if (existing?.checkInAt) throw new AppError(409, 'Presensi masuk sudah tercatat hari ini.', 'ALREADY_CHECKED_IN');

      let status: AttendanceStatus = AttendanceStatus.ON_TIME;
      if (user.shift) {
        const shiftStart = parseTimeToMinutes(user.shift.startTime);
        const tolerance = shiftStart + user.shift.lateToleranceMinutes;
        const currentMinutes = now.getHours() * 60 + now.getMinutes();
        if (currentMinutes > tolerance) status = AttendanceStatus.LATE;
      }

      const attendance = await prisma.attendance.upsert({
        where: { userId_attendanceDate: { userId: user.id, attendanceDate } },
        create: {
          userId: user.id,
          attendanceDate,
          checkInAt: now,
          checkInLat: payload.latitude,
          checkInLng: payload.longitude,
          checkInFaceScore: faceScore,
          status,
        },
        update: {
          checkInAt: now,
          checkInLat: payload.latitude,
          checkInLng: payload.longitude,
          checkInFaceScore: faceScore,
          status,
        },
      });
      return sendSuccess(response, 'Presensi masuk berhasil dicatat.', {
        ...attendance,
        locationName: user.officeLocation.name,
        presenceStatus: 'SEDANG_BEKERJA',
      }, 201);
    }

    const attendance = await prisma.attendance.findUnique({ where: { userId_attendanceDate: { userId: user.id, attendanceDate } } });
    if (!attendance?.checkInAt) throw new AppError(409, 'Presensi masuk belum tercatat.', 'NOT_CHECKED_IN');
    if (attendance.checkOutAt) throw new AppError(409, 'Presensi pulang sudah tercatat hari ini.', 'ALREADY_CHECKED_OUT');

    const workDurationMinutes = Math.round((now.getTime() - attendance.checkInAt.getTime()) / 60000);
    const updated = await prisma.attendance.update({
      where: { id: attendance.id },
      data: {
        checkOutAt: now,
        checkOutLat: payload.latitude,
        checkOutLng: payload.longitude,
        checkOutFaceScore: faceScore,
        workDurationMinutes,
      },
    });
    return sendSuccess(response, 'Presensi pulang berhasil dicatat.', {
      ...updated,
      locationName: user.officeLocation.name,
      presenceStatus: 'SUDAH_PULANG',
    }, 200);
  } catch (error) { next(error); }
}

router.post('/attendance/check-in', (request, response, next) => processAttendance(request, response, next, 'check-in'));
router.post('/attendance/check-out', (request, response, next) => processAttendance(request, response, next, 'check-out'));

router.get('/attendance/history', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const month = typeof request.query.month === 'string' ? request.query.month : `${new Date().getFullYear()}-${String(new Date().getMonth() + 1).padStart(2, '0')}`;
    const status = typeof request.query.status === 'string' ? request.query.status : 'ALL';
    const { start, end } = monthRange(month);
    const statusFilter = status === 'ALL' ? undefined : status === 'IZIN' ? AttendanceStatus.LEAVE : status as AttendanceStatus;

    const records = await prisma.attendance.findMany({
      where: {
        userId: request.user!.id,
        attendanceDate: { gte: start, lt: end },
        ...(statusFilter ? { status: statusFilter } : {}),
      },
      orderBy: { attendanceDate: 'desc' },
    });

    const allMonthRecords = await prisma.attendance.findMany({
      where: { userId: request.user!.id, attendanceDate: { gte: start, lt: end } },
    });
    const summary = {
      totalWorkDurationMinutes: allMonthRecords.reduce((total, item) => total + (item.workDurationMinutes ?? 0), 0),
      ON_TIME: allMonthRecords.filter((item) => item.status === AttendanceStatus.ON_TIME).length,
      LATE: allMonthRecords.filter((item) => item.status === AttendanceStatus.LATE).length,
      LEAVE: allMonthRecords.filter((item) => item.status === AttendanceStatus.LEAVE).length,
      ABSENT: allMonthRecords.filter((item) => item.status === AttendanceStatus.ABSENT).length,
    };
    return sendSuccess(response, 'Riwayat presensi berhasil diambil.', { month, summary, records });
  } catch (error) { next(error); }
});

const leaveSchema = z.object({
  category: z.nativeEnum(LeaveCategory),
  start_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  end_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  reason: z.string().trim().min(10, 'Alasan pengajuan minimal 10 karakter.'),
});

router.post('/leave-requests', upload.single('attachment'), async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = leaveSchema.parse(request.body);
    const startDate = new Date(`${payload.start_date}T00:00:00`);
    const endDate = new Date(`${payload.end_date}T00:00:00`);
    if (endDate < startDate) throw new AppError(422, 'Tanggal selesai tidak boleh mendahului tanggal mulai.', 'INVALID_DATE_RANGE');

    const totalDays = countWeekdays(startDate, endDate);
    if (totalDays < 1) throw new AppError(422, 'Rentang tanggal tidak memiliki hari kerja.', 'INVALID_DATE_RANGE');

    if (payload.category === LeaveCategory.SAKIT && !request.file) {
      throw new AppError(422, 'Lampiran wajib dilampirkan untuk pengajuan sakit.', 'ATTACHMENT_REQUIRED');
    }

    const user = await prisma.user.findUnique({ where: { id: request.user!.id } });
    if (!user) throw new AppError(404, 'Profil karyawan tidak ditemukan.', 'USER_NOT_FOUND');
    if (payload.category === LeaveCategory.CUTI_TAHUNAN && totalDays > user.annualLeaveQuota) {
      throw new AppError(422, 'Jumlah hari cuti melebihi sisa kuota tahunan.', 'INSUFFICIENT_LEAVE_QUOTA');
    }

    const leave = await prisma.leaveRequest.create({
      data: {
        userId: user.id,
        category: payload.category,
        startDate,
        endDate,
        totalDays,
        reason: payload.reason,
        attachmentUrl: request.file ? await uploadAttachment(request.file) : null,
      },
    });
    return sendSuccess(response, 'Pengajuan berhasil dikirim.', leave, 201);
  } catch (error) { next(error); }
});

router.get('/leave-requests', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const records = await prisma.leaveRequest.findMany({
      where: { userId: request.user!.id },
      orderBy: { createdAt: 'desc' },
    });
    return sendSuccess(response, 'Daftar pengajuan berhasil diambil.', records);
  } catch (error) { next(error); }
});

export default router;
