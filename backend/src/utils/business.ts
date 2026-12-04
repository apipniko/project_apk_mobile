import { AppError } from '../middleware/errorHandler';

export function haversineMeters(latitude1: number, longitude1: number, latitude2: number, longitude2: number): number {
  const earthRadiusMeters = 6_371_000;
  const toRadians = (degrees: number) => degrees * Math.PI / 180;
  const latitudeDelta = toRadians(latitude2 - latitude1);
  const longitudeDelta = toRadians(longitude2 - longitude1);
  const phi1 = toRadians(latitude1);
  const phi2 = toRadians(latitude2);
  const value = Math.sin(latitudeDelta / 2) ** 2
    + Math.cos(phi1) * Math.cos(phi2) * Math.sin(longitudeDelta / 2) ** 2;
  return 2 * earthRadiusMeters * Math.asin(Math.sqrt(value));
}

export function cosineSimilarity(vectorA: number[], vectorB: number[]): number {
  if (!Array.isArray(vectorA) || !Array.isArray(vectorB) || vectorA.length !== vectorB.length || vectorA.length === 0) {
    return 0;
  }
  let dotProduct = 0;
  let magnitudeA = 0;
  let magnitudeB = 0;
  for (let index = 0; index < vectorA.length; index += 1) {
    dotProduct += vectorA[index] * vectorB[index];
    magnitudeA += vectorA[index] ** 2;
    magnitudeB += vectorB[index] ** 2;
  }
  if (magnitudeA === 0 || magnitudeB === 0) return 0;
  return dotProduct / (Math.sqrt(magnitudeA) * Math.sqrt(magnitudeB));
}

export function parseTimeToMinutes(time: string): number {
  const [hours, minutes] = time.split(':').map(Number);
  return hours * 60 + minutes;
}

export function countWeekdays(startDate: Date, endDate: Date): number {
  let total = 0;
  const cursor = new Date(startDate);
  cursor.setHours(0, 0, 0, 0);
  const end = new Date(endDate);
  end.setHours(0, 0, 0, 0);
  while (cursor <= end) {
    const day = cursor.getDay();
    if (day !== 0 && day !== 6) total += 1;
    cursor.setDate(cursor.getDate() + 1);
  }
  return total;
}

export function validateGpsAndMock(isMockLocation: boolean, latitude: number, longitude: number, office: { latitude: number; longitude: number; radiusMeters: number }): void {
  if (isMockLocation) {
    throw new AppError(400, 'Lokasi palsu terdeteksi. Presensi tidak dapat diproses.', 'MOCK_LOCATION_DETECTED');
  }
  const distance = haversineMeters(latitude, longitude, office.latitude, office.longitude);
  if (distance > office.radiusMeters) {
    throw new AppError(400, 'Lokasi Anda berada di luar radius kantor.', 'OUT_OF_RADIUS');
  }
}

export function monthRange(month: string): { start: Date; end: Date } {
  const match = /^\d{4}-\d{2}$/.exec(month);
  if (!match) throw new AppError(422, 'Format bulan harus YYYY-MM.', 'VALIDATION_ERROR');
  const [year, monthNumber] = month.split('-').map(Number);
  const start = new Date(year, monthNumber - 1, 1);
  const end = new Date(year, monthNumber, 1);
  if (Number.isNaN(start.getTime()) || start.getMonth() !== monthNumber - 1) {
    throw new AppError(422, 'Bulan tidak valid.', 'VALIDATION_ERROR');
  }
  return { start, end };
}
