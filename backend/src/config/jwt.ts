import type { Secret } from 'jsonwebtoken';

function requiredSecret(name: string): Secret {
  const value = process.env[name];
  if (!value || value.length < 32) {
    throw new Error(`${name} must be configured with at least 32 characters.`);
  }
  return value;
}

export function getAccessTokenSecret(): Secret {
  return requiredSecret('JWT_ACCESS_SECRET');
}

export function getRefreshTokenSecret(): Secret {
  return requiredSecret('JWT_REFRESH_SECRET');
}

export function validateJwtConfiguration(): void {
  const access = getAccessTokenSecret();
  const refresh = getRefreshTokenSecret();
  if (access === refresh) {
    throw new Error('JWT_ACCESS_SECRET and JWT_REFRESH_SECRET must be different.');
  }
}
