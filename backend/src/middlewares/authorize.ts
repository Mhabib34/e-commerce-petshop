import type { Request, Response, NextFunction } from "express";
import { ForbiddenError } from "../errors/ForbiddenError.ts";
import { UnauthorizedError } from "../errors/UnauthorizedError.ts";

// Middleware pabrik (factory) untuk memvalidasi hak akses role pengguna (Authorization Guard)
export function authorize(...roles: string[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    // Pengguna harus melewati middleware 'authenticate' terlebih dahulu (req.user tidak boleh kosong)
    if (!req.user) {
      return next(new UnauthorizedError());
    }
    
    // Verifikasi apakah role pengguna terdaftar dalam daftar role yang diperbolehkan mengakses rute ini
    if (!roles.includes(req.user.role)) {
      return next(new ForbiddenError("Insufficient permissions"));
    }
    next();
  };
}