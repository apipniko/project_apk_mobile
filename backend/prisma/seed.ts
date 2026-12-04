import bcrypt from 'bcryptjs';
import { PrismaClient, AttendanceStatus, LeaveCategory, LeaveStatus, UserRole, UserStatus } from '@prisma/client';

const prisma = new PrismaClient();

async function main(): Promise<void> {
  await prisma.leaveRequest.deleteMany();
  await prisma.attendance.deleteMany();
  await prisma.user.deleteMany();
  await prisma.workShift.deleteMany();
  await prisma.officeLocation.deleteMany();

  const office = await prisma.officeLocation.create({
    data: {
      name: 'Kantor Pusat RAWAN',
      address: 'Jl. Medan Merdeka Barat, Jakarta Pusat',
      latitude: -6.175392,
      longitude: 106.827153,
      radiusMeters: 100,
    },
  });

  const shift = await prisma.workShift.create({
    data: {
      name: 'Shift Reguler',
      startTime: '08:00',
      endTime: '17:00',
      lateToleranceMinutes: 15,
    },
  });

  const adminPassword = await bcrypt.hash('Admin123!', 12);
  const admin = await prisma.user.create({
    data: {
      employeeCode: 'RAW-ADMIN-001',
      fullName: 'Nadia Prameswari',
      email: 'admin@perusahaan.id',
      passwordHash: adminPassword,
      role: UserRole.HR_ADMIN,
      department: 'Sumber Daya Manusia',
      position: 'Human Resources Manager',
      status: UserStatus.ACTIVE,
      annualLeaveQuota: 12,
      shiftId: shift.id,
      officeLocationId: office.id,
    },
  });

  const employeeSeeds = [
    ['RAW-EMP-001', 'Bintang Ramadhan', 'bintang@perusahaan.id', 'Teknologi Informasi', 'Software Engineer'],
    ['RAW-EMP-002', 'Alya Maharani', 'alya@perusahaan.id', 'Sumber Daya Manusia', 'People Partner'],
    ['RAW-EMP-003', 'Rizky Aditya', 'rizky@perusahaan.id', 'Keuangan', 'Staff Keuangan'],
    ['RAW-EMP-004', 'Citra Kusuma', 'citra@perusahaan.id', 'Operasional', 'Staff Operasional'],
    ['RAW-EMP-005', 'Daffa Maulana', 'daffa@perusahaan.id', 'Pemasaran', 'Digital Marketing Specialist'],
  ] as const;

  const employeePassword = await bcrypt.hash('Karyawan123!', 12);
  const employees = [];

  for (const [employeeCode, fullName, email, department, position] of employeeSeeds) {
    employees.push(await prisma.user.create({
      data: {
        employeeCode,
        fullName,
        email,
        passwordHash: employeePassword,
        role: UserRole.KARYAWAN,
        department,
        position,
        status: UserStatus.ACTIVE,
        annualLeaveQuota: 12,
        shiftId: shift.id,
        officeLocationId: office.id,
      },
    }));
  }

  const today = new Date();
  today.setHours(0, 0, 0, 0);

  for (let employeeIndex = 0; employeeIndex < employees.length; employeeIndex += 1) {
    const employee = employees[employeeIndex];

    for (let dayOffset = 13; dayOffset >= 0; dayOffset -= 1) {
      const attendanceDate = new Date(today);
      attendanceDate.setDate(today.getDate() - dayOffset);

      const dayOfWeek = attendanceDate.getDay();
      if (dayOfWeek === 0 || dayOfWeek === 6) continue;

      const cycle = (employeeIndex + dayOffset) % 11;
      let status: AttendanceStatus = AttendanceStatus.ON_TIME;
      let checkInHour = 7;
      let checkInMinute = 48 + (employeeIndex % 4);

      if (cycle === 3 || cycle === 7) {
        status = AttendanceStatus.LATE;
        checkInHour = 8;
        checkInMinute = 20 + employeeIndex;
      } else if (cycle === 5) {
        status = AttendanceStatus.LEAVE;
      } else if (cycle === 9) {
        status = AttendanceStatus.ABSENT;
      }

      const checkIn = new Date(attendanceDate);
      checkIn.setHours(checkInHour, checkInMinute, 0, 0);
      const checkOut = new Date(attendanceDate);
      checkOut.setHours(17, 2 + employeeIndex, 0, 0);

      const workDurationMinutes = status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT
        ? null
        : Math.round((checkOut.getTime() - checkIn.getTime()) / 60000);

      await prisma.attendance.create({
        data: {
          userId: employee.id,
          attendanceDate,
          checkInAt: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : checkIn,
          checkOutAt: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : checkOut,
          checkInLat: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : office.latitude,
          checkInLng: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : office.longitude,
          checkOutLat: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : office.latitude,
          checkOutLng: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : office.longitude,
          checkInFaceScore: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : 0.91,
          checkOutFaceScore: status === AttendanceStatus.LEAVE || status === AttendanceStatus.ABSENT ? null : 0.89,
          status,
          workDurationMinutes,
        },
      });
    }
  }

  const pendingRequests = [
    [employees[0].id, LeaveCategory.SAKIT, 'Diperlukan istirahat dan konsultasi medis.', true],
    [employees[1].id, LeaveCategory.CUTI_TAHUNAN, 'Keperluan keluarga dan istirahat tahunan.', false],
    [employees[2].id, LeaveCategory.IZIN, 'Mengurus keperluan administrasi pribadi.', false],
  ] as const;

  for (let index = 0; index < pendingRequests.length; index += 1) {
    const [userId, category, reason, withAttachment] = pendingRequests[index];
    const start = new Date(today);
    start.setDate(today.getDate() + index + 2);
    const end = new Date(start);
    if (category === LeaveCategory.CUTI_TAHUNAN) end.setDate(end.getDate() + 2);

    await prisma.leaveRequest.create({
      data: {
        userId,
        category,
        startDate: start,
        endDate: end,
        totalDays: 1 + (category === LeaveCategory.CUTI_TAHUNAN ? 2 : 0),
        reason,
        attachmentUrl: withAttachment ? '/uploads/contoh-surat-sakit.pdf' : null,
        status: LeaveStatus.PENDING,
      },
    });
  }

  const approvedStart = new Date(today);
  approvedStart.setDate(today.getDate() - 8);
  await prisma.leaveRequest.create({
    data: {
      userId: employees[3].id,
      category: LeaveCategory.CUTI_KHUSUS,
      startDate: approvedStart,
      endDate: approvedStart,
      totalDays: 1,
      reason: 'Menghadiri acara keluarga inti.',
      status: LeaveStatus.APPROVED,
      reviewedBy: admin.id,
      reviewedAt: new Date(today),
    },
  });

  const rejectedStart = new Date(today);
  rejectedStart.setDate(today.getDate() - 5);
  await prisma.leaveRequest.create({
    data: {
      userId: employees[4].id,
      category: LeaveCategory.IZIN,
      startDate: rejectedStart,
      endDate: rejectedStart,
      totalDays: 1,
      reason: 'Izin menghadiri kegiatan di luar kantor.',
      status: LeaveStatus.REJECTED,
      reviewedBy: admin.id,
      reviewedAt: new Date(today),
      rejectionReason: 'Tanggal yang diajukan bertepatan dengan jadwal pelaksanaan acara penting divisi.',
    },
  });

  console.log('Seed RAWAN berhasil: 1 lokasi, 1 shift, 1 HR_ADMIN, 5 KARYAWAN, presensi, dan pengajuan.');
}

main()
  .catch((error) => {
    console.error('Seed RAWAN gagal:', error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
