import { Router, type Request, type Response, type NextFunction } from 'express';
import bcrypt from 'bcryptjs';
import jwt, { type SignOptions } from 'jsonwebtoken';
import { z } from 'zod';
import { prisma } from '../config/prisma';
import { authenticateJWT } from '../middleware/auth';
import { AppError } from '../middleware/errorHandler';
import { sendSuccess } from '../utils/apiResponse';

const router = Router();

const loginSchema = z.object({
  email: z.string().trim().email('Format email tidak valid.'),
  password: z.string().min(1, 'Kata sandi wajib diisi.'),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(1, 'Refresh token wajib diisi.'),
});

const forgotPasswordSchema = z.object({
  email: z.string().trim().email('Format email tidak valid.'),
});

function createProfile(user: {
  id: string;
  employeeCode: string;
  fullName: string;
  email: string;
  role: 'KARYAWAN' | 'HR_ADMIN';
  department: string;
  position: string;
  status: 'ACTIVE' | 'INACTIVE' | 'INVITED';
  faceEmbedding: unknown;
  faceEnrolledAt: Date | null;
}) {
  return {
    id: user.id,
    employeeCode: user.employeeCode,
    fullName: user.fullName,
    email: user.email,
    role: user.role,
    department: user.department,
    position: user.position,
    status: user.status,
    faceRegistered: user.faceEmbedding != null,
    faceEnrolledAt: user.faceEnrolledAt,
  };
}

function createTokens(profile: ReturnType<typeof createProfile>): {
  accessToken: string;
  refreshToken: string;
} {
  const accessSecret = process.env.JWT_ACCESS_SECRET ?? 'rawan-access-secret-local-development';
  const refreshSecret = process.env.JWT_REFRESH_SECRET ?? 'rawan-refresh-secret-local-development';
  const payload = {
    id: profile.id,
    role: profile.role,
    email: profile.email,
    fullName: profile.fullName,
  };

  return {
    accessToken: jwt.sign(payload, accessSecret, {
      expiresIn: (process.env.JWT_ACCESS_TTL ?? '15m') as SignOptions['expiresIn'],
    }),
    refreshToken: jwt.sign(payload, refreshSecret, {
      expiresIn: (process.env.JWT_REFRESH_TTL ?? '7d') as SignOptions['expiresIn'],
    }),
  };
}

router.post('/login', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const payload = loginSchema.parse(request.body);
    const user = await prisma.user.findUnique({ where: { email: payload.email.toLowerCase() } });

    if (!user || !(await bcrypt.compare(payload.password, user.passwordHash))) {
      throw new AppError(401, 'Email atau kata sandi tidak sesuai.', 'INVALID_CREDENTIALS');
    }

    if (user.status !== 'ACTIVE') {
      throw new AppError(403, 'Akun belum aktif atau telah dinonaktifkan.', 'ACCOUNT_INACTIVE');
    }

    const profile = createProfile(user);
    const tokens = createTokens(profile);
    return sendSuccess(response, 'Berhasil masuk.', { ...tokens, user: profile });
  } catch (error) {
    next(error);
  }
});

router.post('/refresh', async (request: Request, response: Response, next: NextFunction) => {
  try {
    const { refreshToken } = refreshSchema.parse(request.body);
    const refreshSecret = process.env.JWT_REFRESH_SECRET ?? 'rawan-refresh-secret-local-development';

    let payload: jwt.JwtPayload;
    try {
      payload = jwt.verify(refreshToken, refreshSecret) as jwt.JwtPayload;
    } catch {
      throw new AppError(401, 'Refresh token tidak valid atau telah berakhir.', 'INVALID_REFRESH_TOKEN');
    }

    const user = await prisma.user.findUnique({ where: { id: payload.id } });
    if (!user || user.status !== 'ACTIVE') {
      throw new AppError(401, 'Sesi tidak dapat diperbarui.', 'SESSION_INVALID');
    }

    const profile = createProfile(user);
    const tokens = createTokens(profile);
    return sendSuccess(response, 'Sesi berhasil diperbarui.', { ...tokens, user: profile });
  } catch (error) {
    next(error);
  }
});

router.post('/forgot-password', async (request: Request, response: Response, next: NextFunction) => {
  try {
    forgotPasswordSchema.parse(request.body);
    return sendSuccess(
      response,
      'Jika akun terdaftar, petunjuk pemulihan akses akan dikirim ke email kerja.',
    );
  } catch (error) {
    next(error);
  }
});

router.get('/me', authenticateJWT, async (request: Request, response: Response, next: NextFunction) => {
  try {
    const user = await prisma.user.findUnique({ where: { id: request.user?.id } });
    if (!user) {
      throw new AppError(404, 'Profil pengguna tidak ditemukan.', 'USER_NOT_FOUND');
    }

    return sendSuccess(response, 'Profil pengguna berhasil diambil.', createProfile(user));
  } catch (error) {
    next(error);
  }
});

export default router;
