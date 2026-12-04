import type { Response } from 'express';

export interface ApiResponseBody<T = unknown> {
  success: boolean;
  message: string;
  errorCode: string | null;
  data: T | null;
}

export function sendSuccess<T>(
  response: Response,
  message: string,
  data: T | null = null,
  status = 200,
): Response {
  return response.status(status).json({
    success: true,
    message,
    errorCode: null,
    data,
  } satisfies ApiResponseBody<T>);
}

export function sendError(
  response: Response,
  status: number,
  message: string,
  errorCode: string,
  data: unknown = null,
): Response {
  return response.status(status).json({
    success: false,
    message,
    errorCode,
    data,
  } satisfies ApiResponseBody);
}
