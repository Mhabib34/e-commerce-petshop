import type { Request, Response, NextFunction } from "express";
import jwt from "jsonwebtoken";
import { env } from "../config/env.ts";
import { UnauthorizedError } from "../errors/UnauthorizedError.ts";

// Format payload data yang disimpan di dalam token JWT
export interface JwtPayload {
  userId: string;
  role: string;
}

// Menambahkan property custom 'user' bertipe JwtPayload ke interface Request global Express
declare global {
  namespace Express {
    interface Request {
      user?: JwtPayload;
    }
  }
}

// Middleware untuk memverifikasi keaslian token JWT pada request header (Authentication Guard)
export function authenticate(
  req: Request,
  _res: Response,
  next: NextFunction
): void {
  const authHeader = req.headers.authorization;

  // Pastikan header authorization dikirimkan dengan skema Bearer token
  if (!authHeader?.startsWith("Bearer ")) {
    return next(new UnauthorizedError("No token provided"));
  }

  // Ambil token JWT setelah string "Bearer " (karakter ke-7 dst)
  const token = authHeader.slice(7);

  try {
    // Verifikasi keabsahan token menggunakan JWT_SECRET
    const payload = jwt.verify(token, env.JWT_SECRET) as JwtPayload;
    // Sematkan data payload pengguna ke request object agar dapat diakses di middleware/controller berikutnya
    req.user = payload;
    next();
  } catch {
    next(new UnauthorizedError("Invalid or expired token"));
  }
}