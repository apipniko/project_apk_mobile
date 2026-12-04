import type { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { UserRole } from '@prisma/client';
import { AppError } from './errorHandler';

export interface AuthUser {
  id: string;
  role: UserRole;
  email: string;
  fullName: string;
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

export function authenticateJWT(request: Request, _response: Response, next: NextFunction): void {
  const authorization = request.headers.authorization;
  if (!authorization?.startsWith('Bearer ')) {
    throw new AppError(401, 'Token akses tidak ditemukan.', 'UNAUTHORIZED');
  }

  try {
    const payload = jwt.verify(
      authorization.slice(7),
      process.env.JWT_ACCESS_SECRET ?? 'rawan-access-secret-local-development',
    ) as AuthUser;
    request.user = payload;
    next();
  } catch {
    throw new AppError(401, 'Sesi telah berakhir. Silakan masuk kembali.', 'INVALID_OR_EXPIRED_TOKEN');
  }
}

export function requireRole(...roles: UserRole[]) {
  return (request: Request, _response: Response, next: NextFunction): void => {
    if (!request.user || !roles.includes(request.user.role)) {
      throw new AppError(403, 'Anda tidak memiliki akses untuk melakukan tindakan ini.', 'FORBIDDEN');
    }
    next();
  };
}
