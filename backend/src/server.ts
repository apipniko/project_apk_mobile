import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import authRoutes from './routes/authRoutes';
import employeeRoutes from './routes/employeeRoutes';
import hrRoutes from './routes/hrRoutes';
import { globalErrorHandler } from './middleware/errorHandler';
import { sendSuccess } from './utils/apiResponse';
import { validateJwtConfiguration } from './config/jwt';

const app = express();
const port = Number(process.env.PORT ?? 3000);

validateJwtConfiguration();

app.use(helmet());
app.use(cors({ origin: process.env.CORS_ORIGIN ?? '*' }));
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));
app.use('/uploads', express.static(process.env.UPLOAD_DIR ?? './uploads'));

app.get('/api/health', (_request, response) => {
  sendSuccess(response, 'Layanan RAWAN API berjalan.', { service: 'RAWAN API' });
});

app.use('/api/auth', authRoutes);
app.use('/api/employee', employeeRoutes);
app.use('/api/hr', hrRoutes);

app.use((_request, response) => {
  response.status(404).json({
    success: false,
    message: 'Endpoint tidak ditemukan.',
    errorCode: 'NOT_FOUND',
    data: null,
  });
});

app.use(globalErrorHandler);

app.listen(port, '0.0.0.0', () => {
  console.log(`RAWAN API berjalan pada http://0.0.0.0:${port}`);
});
