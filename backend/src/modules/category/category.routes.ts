import { Router } from "express";
import { categoryController } from "./category.controller.ts";
import { authenticate } from "../../middlewares/authenticate.ts";
import { authorize } from "../../middlewares/authorize.ts";

export const categoryRoutes = Router();

// Endpoint publik untuk mendapatkan seluruh list kategori
categoryRoutes.get("/", categoryController.getAll);
// Endpoint membuat kategori baru (hanya boleh diakses oleh ADMIN)
categoryRoutes.post("/", authenticate, authorize("ADMIN"), categoryController.create);
// Endpoint memperbarui kategori berdasarkan ID (hanya boleh diakses oleh ADMIN)
categoryRoutes.put("/:id", authenticate, authorize("ADMIN"), categoryController.update);
// Endpoint menghapus kategori berdasarkan ID (hanya boleh diakses oleh ADMIN)
categoryRoutes.delete("/:id", authenticate, authorize("ADMIN"), categoryController.delete);