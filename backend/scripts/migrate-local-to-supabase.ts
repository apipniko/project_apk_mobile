import 'dotenv/config';
import { Prisma, PrismaClient } from '@prisma/client';

const sourceUrl =
  process.env.MIGRATION_SOURCE_DATABASE_URL ??
  'postgresql://rawan:rawan_password@localhost:5432/rawan_db?schema=public';
const targetUrl = process.env.DIRECT_URL ?? process.env.DATABASE_URL;

if (!targetUrl) {
  throw new Error('DIRECT_URL atau DATABASE_URL Supabase wajib diisi.');
}

const source = new PrismaClient({ datasources: { db: { url: sourceUrl } } });
const target = new PrismaClient({ datasources: { db: { url: targetUrl } } });

async function copyAll(): Promise<void> {
  await source.$connect();
  await target.$connect();

  const [officeLocations, workShifts, users, attendances, leaveRequests] = await Promise.all([
    source.officeLocation.findMany(),
    source.workShift.findMany(),
    source.user.findMany(),
    source.attendance.findMany(),
    source.leaveRequest.findMany(),
  ]);

  await target.$transaction(async (tx) => {
    await tx.leaveRequest.deleteMany();
    await tx.attendance.deleteMany();
    await tx.user.deleteMany();
    await tx.workShift.deleteMany();
    await tx.officeLocation.deleteMany();

    if (officeLocations.length) await tx.officeLocation.createMany({ data: officeLocations });
    if (workShifts.length) await tx.workShift.createMany({ data: workShifts });
    if (users.length) {
      await tx.user.createMany({
        data: users.map((user) => ({
          ...user,
          faceEmbedding: user.faceEmbedding === null ? Prisma.DbNull : user.faceEmbedding,
        })),
      });
    }
    if (attendances.length) await tx.attendance.createMany({ data: attendances });
    if (leaveRequests.length) await tx.leaveRequest.createMany({ data: leaveRequests });
  }, { timeout: 120000 });

  const [targetOfficeLocations, targetWorkShifts, targetUsers, targetAttendances, targetLeaveRequests] = await Promise.all([
    target.officeLocation.count(),
    target.workShift.count(),
    target.user.count(),
    target.attendance.count(),
    target.leaveRequest.count(),
  ]);

  console.log(JSON.stringify({
    officeLocations: [officeLocations.length, targetOfficeLocations],
    workShifts: [workShifts.length, targetWorkShifts],
    users: [users.length, targetUsers],
    attendances: [attendances.length, targetAttendances],
    leaveRequests: [leaveRequests.length, targetLeaveRequests],
  }, null, 2));

  const complete =
    officeLocations.length === targetOfficeLocations &&
    workShifts.length === targetWorkShifts &&
    users.length === targetUsers &&
    attendances.length === targetAttendances &&
    leaveRequests.length === targetLeaveRequests;

  if (!complete) throw new Error('Jumlah data sumber dan target tidak sama.');
}

copyAll()
  .then(async () => {
    await source.$disconnect();
    await target.$disconnect();
  })
  .catch(async (error: unknown) => {
    await source.$disconnect();
    await target.$disconnect();
    console.error(error instanceof Error ? error.message : error);
    process.exitCode = 1;
  });