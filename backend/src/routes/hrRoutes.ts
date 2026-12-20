import { Router, type NextFunction, type Request, type Response } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { AttendanceStatus, LeaveStatus, UserRole, UserStatus } from '@prisma/client';
import { prisma } from '../config/prisma';
import { authenticateJWT, requireRole } from '../middleware/auth';
import { AppError } from '../middleware/errorHandler';
import { sendSuccess } from '../utils/apiResponse';
import { monthRange } from '../utils/business';

const router = Router();
router.use(authenticateJWT, requireRole('HR_ADMIN'));

const safeUserSelect = {
  id: true,
  employeeCode: true,
  fullName: true,
  email: true,
  role: true,
  department: true,
  position: true,
  status: true,
  annualLeaveQuota: true,
  faceEnrolledAt: true,
  shiftId: true,
  officeLocationId: true,
  createdAt: true,
  updatedAt: true,
} as const;

const getRouteParameter = (request: Request, name: string): string => {
  const value = request.params[name];
  return Array.isArray(value) ? value[0] : value;
};

router.get('/dashboard', async (_request: Request, response: Response, next: NextFunction) => {
  try {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const tomorrow = new Date(today);
    tomorrow.setDate(today.getDate() + 1);

    const [activeEmployees, todayAttendances, pendingCount, pendingRequests] = await Promise.all([
      prisma.user.count({ where: { role: UserRole.KARYAWAN, status: UserStatus.ACTIVE } }),
      prisma.attendance.findMany({ where: { attendanceDate: { gte: today, lt: tomorrow } } }),
      prisma.leaveRequest.count({ where: { status: LeaveStatus.PENDING } }),
      prisma.leaveRequest.findMany({
        where: { status: LeaveStatus.PENDING },
        include: { user: { select: safeUserSelect } },
        orderBy: { createdAt: 'asc' },
        take: 5,
      }),
    ]);

    const hadAttendance = todayAttendances.filter((item) => item.checkInAt != null).length;
    const late = todayAttendances.filter((item) => item.status === AttendanceStatus.LATE).length;
    const leave = todayAttendances.filter((item) => item.status === AttendanceStatus.LEAVE).length;

    return sendSuccess(response, 'Dashboard HR berhasil diambil.', {
      date: today,
      totalActiveEmployees: activeEmployees,
      hadir: todayAttendances.filter((item) => item.status === AttendanceStatus.ON_TIME).length,
      terlambat: late,
      izinCuti: leave,
      belumHadir: Math.max(activeEmployees - hadAttendance - leave, 0),
      pendingCount,
      pendingRequests,
    });
  } catch (error) { next(error); }
});

router.get('/attendances', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const dateString = typeof request.query.date === 'string' ? request.query.date : new Date().toISOString().slice(0, 10);
    const date = new Date(`${dateString}T00:00:00`);
    if (Number.isNaN(date.getTime())) throw new AppError(422, 'Format tanggal harus YYYY-MM-DD.', 'VALIDATION_ERROR');
    const tomorrow = new Date(date);
    tomorrow.setDate(date.getDate() + 1);
    const search = typeof request.query.search === 'string' ? request.query.search.trim() : '';
    const status = typeof request.query.status === 'string' ? request.query.status : '';

    const records = await prisma.attendance.findMany({
      where: {
        attendanceDate: { gte: date, lt: tomorrow },
        ...(status && status !== 'ALL' ? { status: status as AttendanceStatus } : {}),
        ...(search ? { user: { OR: [
          { fullName: { contains: search, mode: 'insensitive' } },
          { employeeCode: { contains: search, mode: 'insensitive' } },
        ] } } : {}),
      },
      include: { user: { select: safeUserSelect } },
      orderBy: { checkInAt: 'asc' },
    });

    return sendSuccess(response, 'Daftar presensi harian berhasil diambil.', { date, records });
  } catch (error) { next(error); }
});

router.get('/attendances/:id', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const record = await prisma.attendance.findUnique({
      where: { id: getRouteParameter(request, 'id') },
      include: { user: { select: safeUserSelect } },
    });
    if (!record) throw new AppError(404, 'Data presensi tidak ditemukan.', 'ATTENDANCE_NOT_FOUND');

    const history = await prisma.attendance.findMany({
      where: { userId: record.userId },
      orderBy: { attendanceDate: 'desc' },
      take: 10,
    });
    return sendSuccess(response, 'Detail presensi berhasil diambil.', { record, history });
  } catch (error) { next(error); }
});

router.get('/employees', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const search = typeof request.query.search === 'string' ? request.query.search.trim() : '';
    const status = typeof request.query.status === 'string' ? request.query.status : '';
    const department = typeof request.query.department === 'string' ? request.query.department.trim() : '';

    const employees = await prisma.user.findMany({
      where: {
        role: UserRole.KARYAWAN,
        ...(status && status !== 'ALL' ? { status: status as UserStatus } : {}),
        ...(department ? { department } : {}),
        ...(search ? { OR: [
          { fullName: { contains: search, mode: 'insensitive' } },
          { employeeCode: { contains: search, mode: 'insensitive' } },
          { email: { contains: search, mode: 'insensitive' } },
        ] } : {}),
      },
      select: { ...safeUserSelect, shift: true, officeLocation: true },
      orderBy: { fullName: 'asc' },
    });
    return sendSuccess(response, 'Daftar karyawan berhasil diambil.', employees);
  } catch (error) { next(error); }
});

router.get('/employees/:id', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const employee = await prisma.user.findUnique({
      where: { id: getRouteParameter(request, 'id') },
      select: { ...safeUserSelect, shift: true, officeLocation: true },
    });
    if (!employee) throw new AppError(404, 'Data karyawan tidak ditemukan.', 'EMPLOYEE_NOT_FOUND');
    return sendSuccess(response, 'Detail karyawan berhasil diambil.', employee);
  } catch (error) { next(error); }
});

const officeLocationSchema = z.object({
  name: z.string().trim().min(2).max(120),
  address: z.string().trim().min(3).max(255),
  latitude: z.number().finite().min(-90).max(90),
  longitude: z.number().finite().min(-180).max(180),
  radius_meters: z.number().int().min(1).max(100_000),
});

router.get('/office-locations', async (_request: Request, response: Response, next: NextFunction) => {
  try {
    const locations = await prisma.officeLocation.findMany({
      select: {
        id: true,
        name: true,
        address: true,
        latitude: true,
        longitude: true,
        radiusMeters: true,
        _count: { select: { users: true } },
      },
      orderBy: { name: 'asc' },
    });
    return sendSuccess(response, 'Daftar lokasi kantor berhasil diambil.', locations);
  } catch (error) { next(error); }
});

router.post('/office-locations', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = officeLocationSchema.parse(request.body);
    const location = await prisma.officeLocation.create({
      data: {
        name: payload.name,
        address: payload.address,
        latitude: payload.latitude,
        longitude: payload.longitude,
        radiusMeters: payload.radius_meters,
      },
    });
    return sendSuccess(response, 'Lokasi kantor berhasil ditambahkan.', location, 201);
  } catch (error) { next(error); }
});

router.put('/office-locations/:id', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = officeLocationSchema.parse(request.body);
    const id = getRouteParameter(request, 'id');
    const existing = await prisma.officeLocation.findUnique({ where: { id }, select: { id: true } });
    if (!existing) throw new AppError(404, 'Lokasi kantor tidak ditemukan.', 'OFFICE_LOCATION_NOT_FOUND');

    const location = await prisma.officeLocation.update({
      where: { id },
      data: {
        name: payload.name,
        address: payload.address,
        latitude: payload.latitude,
        longitude: payload.longitude,
        radiusMeters: payload.radius_meters,
      },
    });
    return sendSuccess(response, 'Lokasi kantor berhasil diperbarui.', location);
  } catch (error) { next(error); }
});

const officeLocationEmployeesSchema = z.object({
  employee_ids: z.array(z.string().trim().min(1)),
});

router.put('/office-locations/:id/employees', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = officeLocationEmployeesSchema.parse(request.body);
    const id = getRouteParameter(request, 'id');
    const location = await prisma.officeLocation.findUnique({ where: { id }, select: { id: true } });
    if (!location) throw new AppError(404, 'Lokasi kantor tidak ditemukan.', 'OFFICE_LOCATION_NOT_FOUND');

    const employeeIds = [...new Set(payload.employee_ids)];
    const employees = employeeIds.length === 0
      ? []
      : await prisma.user.findMany({
        where: { id: { in: employeeIds }, role: UserRole.KARYAWAN },
        select: { id: true },
      });
    if (employees.length !== employeeIds.length) {
      throw new AppError(422, 'Satu atau beberapa karyawan yang dipilih tidak valid.', 'INVALID_EMPLOYEE_SELECTION');
    }

    await prisma.$transaction(async (transaction) => {
      await transaction.user.updateMany({
        where: {
          role: UserRole.KARYAWAN,
          officeLocationId: id,
          ...(employeeIds.length > 0 ? { id: { notIn: employeeIds } } : {}),
        },
        data: { officeLocationId: null },
      });
      if (employeeIds.length > 0) {
        await transaction.user.updateMany({
          where: { id: { in: employeeIds }, role: UserRole.KARYAWAN },
          data: { officeLocationId: id },
        });
      }
    });

    return sendSuccess(response, 'Karyawan pada lokasi kantor berhasil diperbarui.', {
      locationId: id,
      employeeCount: employeeIds.length,
    });
  } catch (error) { next(error); }
});

const employeeCreateSchema = z.object({
  employee_code: z.string().trim().min(3),
  full_name: z.string().trim().min(3),
  email: z.string().trim().email(),
  password: z.string().min(12, 'Sandi awal minimal 12 karakter.'),
  department: z.string().trim().min(2),
  position: z.string().trim().min(2),
  annual_leave_quota: z.number().int().min(0).default(12),
  shift_id: z.string().optional(),
  office_location_id: z.string().optional(),
});

router.post('/employees', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = employeeCreateSchema.parse(request.body);
    const existing = await prisma.user.findFirst({
      where: { OR: [{ email: payload.email.toLowerCase() }, { employeeCode: payload.employee_code }] },
    });
    if (existing) throw new AppError(409, 'Email atau kode karyawan sudah digunakan.', 'EMPLOYEE_ALREADY_EXISTS');

    const employee = await prisma.user.create({
      data: {
        employeeCode: payload.employee_code,
        fullName: payload.full_name,
        email: payload.email.toLowerCase(),
        passwordHash: await bcrypt.hash(payload.password, 12),
        role: UserRole.KARYAWAN,
        department: payload.department,
        position: payload.position,
        status: UserStatus.INVITED,
        annualLeaveQuota: payload.annual_leave_quota,
        shiftId: payload.shift_id,
        officeLocationId: payload.office_location_id,
      },
      select: safeUserSelect,
    });
    return sendSuccess(response, 'Undangan karyawan berhasil dibuat.', employee, 201);
  } catch (error) { next(error); }
});

const employeeUpdateSchema = z.object({
  employee_code: z.string().trim().min(3).optional(),
  full_name: z.string().trim().min(3).optional(),
  email: z.string().trim().email().optional(),
  department: z.string().trim().min(2).optional(),
  position: z.string().trim().min(2).optional(),
  annual_leave_quota: z.number().int().min(0).optional(),
  shift_id: z.string().nullable().optional(),
  office_location_id: z.string().nullable().optional(),
});

router.put('/employees/:id', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = employeeUpdateSchema.parse(request.body);
    const employee = await prisma.user.findUnique({ where: { id: getRouteParameter(request, 'id') } });
    if (!employee) throw new AppError(404, 'Data karyawan tidak ditemukan.', 'EMPLOYEE_NOT_FOUND');

    const updated = await prisma.user.update({
      where: { id: employee.id },
      data: {
        ...(payload.employee_code ? { employeeCode: payload.employee_code } : {}),
        ...(payload.full_name ? { fullName: payload.full_name } : {}),
        ...(payload.email ? { email: payload.email.toLowerCase() } : {}),
        ...(payload.department ? { department: payload.department } : {}),
        ...(payload.position ? { position: payload.position } : {}),
        ...(payload.annual_leave_quota !== undefined ? { annualLeaveQuota: payload.annual_leave_quota } : {}),
        ...(payload.shift_id !== undefined ? { shiftId: payload.shift_id } : {}),
        ...(payload.office_location_id !== undefined ? { officeLocationId: payload.office_location_id } : {}),
      },
      select: safeUserSelect,
    });
    return sendSuccess(response, 'Data karyawan berhasil diperbarui.', updated);
  } catch (error) { next(error); }
});

const statusSchema = z.object({ status: z.enum(['ACTIVE', 'INACTIVE']) });
router.patch('/employees/:id/status', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = statusSchema.parse(request.body);
    const employee = await prisma.user.findUnique({ where: { id: getRouteParameter(request, 'id') } });
    if (!employee) throw new AppError(404, 'Data karyawan tidak ditemukan.', 'EMPLOYEE_NOT_FOUND');
    const updated = await prisma.user.update({
      where: { id: employee.id },
      data: { status: payload.status === 'ACTIVE' ? UserStatus.ACTIVE : UserStatus.INACTIVE },
      select: safeUserSelect,
    });
    return sendSuccess(response, payload.status === 'ACTIVE' ? 'Akun karyawan diaktifkan.' : 'Akun karyawan dinonaktifkan.', updated);
  } catch (error) { next(error); }
});

router.get('/leave-requests', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const status = typeof request.query.status === 'string' ? request.query.status : 'ALL';
    const records = await prisma.leaveRequest.findMany({
      where: status === 'ALL' ? {} : { status: status as LeaveStatus },
      include: { user: { select: safeUserSelect }, reviewer: { select: safeUserSelect } },
      orderBy: { createdAt: 'desc' },
    });
    const pendingCount = await prisma.leaveRequest.count({ where: { status: LeaveStatus.PENDING } });
    const completedCount = await prisma.leaveRequest.count({ where: { status: { in: [LeaveStatus.APPROVED, LeaveStatus.REJECTED] } } });
    return sendSuccess(response, 'Daftar pengajuan berhasil diambil.', { pendingCount, completedCount, records });
  } catch (error) { next(error); }
});

router.get('/leave-requests/:id', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const record = await prisma.leaveRequest.findUnique({
      where: { id: getRouteParameter(request, 'id') },
      include: { user: { select: safeUserSelect }, reviewer: { select: safeUserSelect } },
    });
    if (!record) throw new AppError(404, 'Pengajuan tidak ditemukan.', 'LEAVE_REQUEST_NOT_FOUND');
    return sendSuccess(response, 'Detail pengajuan berhasil diambil.', record);
  } catch (error) { next(error); }
});

router.patch('/leave-requests/:id/approve', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const leave = await prisma.leaveRequest.findUnique({ where: { id: getRouteParameter(request, 'id') }, include: { user: { select: safeUserSelect } } });
    if (!leave) throw new AppError(404, 'Pengajuan tidak ditemukan.', 'LEAVE_REQUEST_NOT_FOUND');
    if (leave.status !== LeaveStatus.PENDING) throw new AppError(409, 'Pengajuan sudah diproses.', 'LEAVE_REQUEST_ALREADY_PROCESSED');

    const result = await prisma.$transaction(async (transaction) => {
      if (leave.category === 'CUTI_TAHUNAN') {
        if (leave.user.annualLeaveQuota < leave.totalDays) {
          throw new AppError(422, 'Sisa kuota cuti tahunan tidak mencukupi.', 'INSUFFICIENT_LEAVE_QUOTA');
        }
        await transaction.user.update({
          where: { id: leave.userId },
          data: { annualLeaveQuota: { decrement: leave.totalDays } },
        });

        const cursor = new Date(leave.startDate);
        cursor.setHours(0, 0, 0, 0);
        const end = new Date(leave.endDate);
        end.setHours(0, 0, 0, 0);
        while (cursor <= end) {
          const day = cursor.getDay();
          if (day !== 0 && day !== 6) {
            await transaction.attendance.upsert({
              where: { userId_attendanceDate: { userId: leave.userId, attendanceDate: new Date(cursor) } },
              create: { userId: leave.userId, attendanceDate: new Date(cursor), status: AttendanceStatus.LEAVE },
              update: { status: AttendanceStatus.LEAVE },
            });
          }
          cursor.setDate(cursor.getDate() + 1);
        }
      }

      return transaction.leaveRequest.update({
        where: { id: leave.id },
        data: {
          status: LeaveStatus.APPROVED,
          reviewedBy: request.user!.id,
          reviewedAt: new Date(),
          rejectionReason: null,
        },
        include: { user: { select: safeUserSelect } },
      });
    });

    return sendSuccess(response, 'Pengajuan cuti atau izin telah disetujui.', result);
  } catch (error) { next(error); }
});

const rejectSchema = z.object({ rejection_reason: z.string().trim().min(10, 'Alasan penolakan minimal 10 karakter.') });
router.patch('/leave-requests/:id/reject', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = rejectSchema.parse(request.body);
    const leave = await prisma.leaveRequest.findUnique({ where: { id: getRouteParameter(request, 'id') } });
    if (!leave) throw new AppError(404, 'Pengajuan tidak ditemukan.', 'LEAVE_REQUEST_NOT_FOUND');
    if (leave.status !== LeaveStatus.PENDING) throw new AppError(409, 'Pengajuan sudah diproses.', 'LEAVE_REQUEST_ALREADY_PROCESSED');

    const updated = await prisma.leaveRequest.update({
      where: { id: leave.id },
      data: {
        status: LeaveStatus.REJECTED,
        reviewedBy: request.user!.id,
        reviewedAt: new Date(),
        rejectionReason: payload.rejection_reason,
      },
    });
    return sendSuccess(response, 'Pengajuan telah ditolak.', updated);
  } catch (error) { next(error); }
});

router.get('/reports/attendance', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const month = typeof request.query.month === 'string' ? request.query.month : `${new Date().getFullYear()}-${String(new Date().getMonth() + 1).padStart(2, '0')}`;
    const department = typeof request.query.department === 'string' ? request.query.department : '';
    const { start, end } = monthRange(month);

    const employees = await prisma.user.findMany({
      where: { role: UserRole.KARYAWAN, ...(department ? { department } : {}) },
      include: { attendances: { where: { attendanceDate: { gte: start, lt: end } } } },
      orderBy: { fullName: 'asc' },
    });

    let hadir = 0;
    let terlambat = 0;
    let izinCuti = 0;
    let alpha = 0;
    const details = employees.map((employee) => {
      const onTime = employee.attendances.filter((item) => item.status === AttendanceStatus.ON_TIME).length;
      const late = employee.attendances.filter((item) => item.status === AttendanceStatus.LATE).length;
      const leave = employee.attendances.filter((item) => item.status === AttendanceStatus.LEAVE).length;
      const absent = employee.attendances.filter((item) => item.status === AttendanceStatus.ABSENT).length;
      hadir += onTime;
      terlambat += late;
      izinCuti += leave;
      alpha += absent;
      return {
        employeeId: employee.id,
        employeeCode: employee.employeeCode,
        fullName: employee.fullName,
        department: employee.department,
        hadir: onTime,
        terlambat: late,
        izinCuti: leave,
        alpha: absent,
        totalWorkDurationMinutes: employee.attendances.reduce((total, item) => total + (item.workDurationMinutes ?? 0), 0),
      };
    });

    const totalScheduled = details.reduce((total, item) => total + item.hadir + item.terlambat + item.izinCuti + item.alpha, 0);
    const attendancePercentage = totalScheduled === 0 ? 0 : Number((((hadir + terlambat) / totalScheduled) * 100).toFixed(2));
    return sendSuccess(response, 'Laporan kehadiran berhasil dihitung.', {
      month,
      department: department || 'SEMUA_DIVISI',
      attendancePercentage,
      summary: { hadir, terlambat, izinCuti, alpha },
      employees: details,
    });
  } catch (error) { next(error); }
});

router.get('/reports/attendance/export', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const month = typeof request.query.month === 'string' ? request.query.month : `${new Date().getFullYear()}-${String(new Date().getMonth() + 1).padStart(2, '0')}`;
    const department = typeof request.query.department === 'string' ? request.query.department : '';
    const format = typeof request.query.format === 'string' ? request.query.format : 'csv';
    if (format !== 'csv') throw new AppError(422, 'Format ekspor yang tersedia saat ini adalah CSV.', 'UNSUPPORTED_EXPORT_FORMAT');

    const { start, end } = monthRange(month);
    const employees = await prisma.user.findMany({
      where: { role: UserRole.KARYAWAN, ...(department ? { department } : {}) },
      include: { attendances: { where: { attendanceDate: { gte: start, lt: end } } } },
      orderBy: { fullName: 'asc' },
    });

    const rows = [['Kode NIP', 'Nama', 'Divisi', 'Hadir', 'Terlambat', 'Izin/Cuti', 'Alpha', 'Total Jam Kerja']];
    for (const employee of employees) {
      const onTime = employee.attendances.filter((item) => item.status === AttendanceStatus.ON_TIME).length;
      const late = employee.attendances.filter((item) => item.status === AttendanceStatus.LATE).length;
      const leave = employee.attendances.filter((item) => item.status === AttendanceStatus.LEAVE).length;
      const absent = employee.attendances.filter((item) => item.status === AttendanceStatus.ABSENT).length;
      const minutes = employee.attendances.reduce((total, item) => total + (item.workDurationMinutes ?? 0), 0);
      rows.push([employee.employeeCode, employee.fullName, employee.department, String(onTime), String(late), String(leave), String(absent), `${(minutes / 60).toFixed(2)} jam`]);
    }

    const csv = '\uFEFF' + rows.map((row) => row.map((cell) => `"${cell.replace(/"/g, '""')}"`).join(',')).join('\r\n');
    response.setHeader('Content-Type', 'text/csv; charset=utf-8');
    response.setHeader('Content-Disposition', `attachment; filename="laporan-kehadiran-${month}.csv"`);
    return response.status(200).send(csv);
  } catch (error) { next(error); }
});

export default router;
