import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";

export const getFixedSalaries = async (req, res) => {
  try {
    // Return latest fixed salary settings, including the manager (createdBy)
    const settings = await prisma.fixedSalarySetting.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        createdBy: {
          select: {
            id: true,
            name: true,
            email: true,
          }
        }
      }
    });

    return res.status(200).json({
      success: true,
      fixedSalaries: settings
    });
  } catch (err) {
    errorChecking(res, err);
  }
};
