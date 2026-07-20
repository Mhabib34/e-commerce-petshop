import type { Request, Response, NextFunction } from "express";
import { AppError } from "../errors/AppError.ts";
import { ValidationError } from "../errors/ValidationError.ts";
import { ZodError } from "zod";

// Middleware penangan error terpusat Express untuk seluruh rute/aplikasi
export function errorHandler(
  err: unknown,
  _req: Request,
  res: Response,
  _next: NextFunction
): void {
  // Tangani kesalahan validasi skema input dari pustaka Zod (ZodError)
  if (err instanceof ZodError) {
    const errors: Record<string, string[]> = {};
    const messages: string[] = [];
    
    // Petakan setiap kegagalan field untuk dikembalikan sebagai repsons API terstruktur
    for (const issue of err.issues) {
      const key = issue.path.join(".") || "root";
      if (!errors[key]) errors[key] = [];
      errors[key]!.push(issue.message);
      messages.push(issue.message);
    }
    res.status(422).json({
      success: false,
      message: messages.join(", ") || "Validation failed",
      errors,
    });
    return;
  }

  // Tangani ValidationError (kustomasi error validasi internal aplikasi)
  if (err instanceof ValidationError) {
    res.status(err.statusCode).json({
      success: false,
      message: err.message,
      errors: err.errors,
    });
    return;
  }

  // Tangani AppError (kustomasi base error internal untuk bad request, unauthorized, dll)
  if (err instanceof AppError) {
    res.status(err.statusCode).json({
      success: false,
      message: err.message,
      code: err.code,
    });
    return;
  }

  // Tangani kegagalan sistem umum yang tidak terduga (Internal Server Error 500)
  console.error("[Unhandled Error]", err);
  res.status(500).json({
    success: false,
    message: "Internal server error",
  });
}