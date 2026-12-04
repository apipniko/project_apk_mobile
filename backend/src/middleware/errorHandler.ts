import type { NextFunction, Request, Response } from 'express';
import { ZodError } from 'zod';
import { sendError } from '../utils/apiResponse';

export class AppError extends Error {
  constructor(
    public statusCode: number,
    message: string,
    public errorCode: string,
  ) {
    super(message);
  }
}

export function globalErrorHandler(
  error: unknown,
  _request: Request,
  response: Response,
  _next: NextFunction,
): Response {
  if (error instanceof ZodError) {
    const data = error.issues.map((issue) => ({
      field: issue.path.join('.'),
      message: issue.message,
    }));
    return sendError(response, 422, 'Data yang dikirim tidak valid.', 'VALIDATION_ERROR', data);
  }

  if (error instanceof AppError) {
    return sendError(response, error.statusCode, error.message, error.errorCode);
  }

  console.error(error);
  return sendError(
    response,
    500,
    'Terjadi kesalahan pada server.',
    'INTERNAL_SERVER_ERROR',
  );
}
