// Kelas dasar (base class) untuk penanganan error kustom aplikasi (Custom Operation Error)
export class AppError extends Error {
  constructor(
    public override readonly message: string, // Pesan kesalahan/error info
    public readonly statusCode: number,       // Kode status HTTP (misal: 400, 401, 403, 404)
    public readonly code?: string              // Kode kesalahan khusus aplikasi (opsional)
  ) {
    super(message);
    this.name = this.constructor.name;
    // Mengamankan stack trace kesalahan agar tidak menyertakan pemanggilan constructor kelas ini sendiri
    Error.captureStackTrace(this, this.constructor);
  }
}   