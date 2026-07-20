// import express from "express";
// import cors from "cors";
// import path from "path";
// import { errorHandler } from "./middlewares/errorHandler.ts";
// import { router } from "./routes/index.ts";

// export const app = express();

// // Middlewares
// app.use(
//   cors({
//     origin: "http://localhost:5173",
//     credentials: true,
//   })
// );
// app.use(express.json());
// app.use(express.urlencoded({ extended: true }));

// // Static files
// app.use("/uploads", express.static(path.resolve("uploads")));

// // Routes
// app.use("/api", router);

// // 404 handler
// app.use((_req, res) => {
//   res.status(404).json({ success: false, message: "Route not found" });
// });

// // Global error handler
// app.use(errorHandler);

import express from "express";
import cors from "cors";
import path from "path";
import { errorHandler } from "./middlewares/errorHandler.ts";
import { router } from "./routes/index.ts";

// Inisialisasi aplikasi Express
export const app = express();

// Konfigurasi Asal Request (Allowed Origins) yang diizinkan berinteraksi dengan API
const allowedOrigins = ["http://localhost:5173"];

app.use(
  cors({
    origin: (origin, callback) => {
      // Izinkan request tanpa origin (seperti client Postman atau aplikasi mobile native)
      if (!origin) return callback(null, true);

      // Izinkan jika origin terdaftar atau merupakan port localhost dinamis (dev mode)
      if (
        allowedOrigins.includes(origin) ||
        /^http:\/\/localhost:\d+$/.test(origin)
      ) {
        return callback(null, true);
      }
      callback(new Error("Not allowed by CORS"));
    },
    credentials: true, // Izinkan pengiriman cookies / header otentikasi lintas origin
  })
);

// Middleware untuk mem-parsing request body berformat JSON
app.use(express.json());
// Middleware untuk mem-parsing request body berformat urlencoded (form submission)
app.use(express.urlencoded({ extended: true }));

// Rute statis untuk mengakses file gambar produk yang diunggah
app.use("/uploads", express.static(path.resolve("uploads")));

// Delegasikan seluruh permintaan API dengan prefix /api ke file index router
app.use("/api", router);

// Penanganan fallback jika rute API yang diakses tidak ditemukan (404 Not Found)
app.use((_req, res) => {
  res.status(404).json({ success: false, message: "Route not found" });
});

// Middleware penangan error terpusat global (Global Error Handler)
app.use(errorHandler);