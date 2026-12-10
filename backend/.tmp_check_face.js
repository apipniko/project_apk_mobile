require('dotenv').config();
const { PrismaClient } = require('@prisma/client');

const prisma = new PrismaClient();

async function main() {
  const user = await prisma.user.findUnique({
    where: { email: 'bintang@perusahaan.id' },
    select: { email: true, faceEmbedding: true, faceEnrolledAt: true },
  });
  const length = Array.isArray(user?.faceEmbedding) ? user.faceEmbedding.length : null;
  console.log(`DB=${user?.email}|faceEmbeddingLength=${length}|faceEnrolledAt=${user?.faceEnrolledAt?.toISOString()}`);
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
