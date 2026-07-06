import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { categoryService } from "./category.service.ts";

const createSchema = z.object({
  name: z.string().min(1),
});

const updateSchema = createSchema.partial();

export const categoryController = {
  async getAll(req: Request, res: Response, next: NextFunction) {
    try {
      const data = await categoryService.getAll();
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  async create(req: Request, res: Response, next: NextFunction) {
    try {
      const body = createSchema.parse(req.body);
      const slug = body.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)/g, '');
      const data = await categoryService.create({ ...body, slug });
      res.status(201).json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  async update(req: Request, res: Response, next: NextFunction) {
    try {
      const body = updateSchema.parse(req.body);
      const id = req.params["id"] as string;
      
      const payload: any = { ...body };
      if (body.name) {
        payload.slug = body.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)/g, '');
      }

      const data = await categoryService.update(id, payload);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  async delete(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      await categoryService.delete(id);
      res.json({ success: true, message: "Category deleted" });
    } catch (err) {
      next(err);
    }
  },
};