// This is file is for the employees to get their department salaries. 

import prisma from '../../../config/prisma.js'
import { errorChecking } from '../../utils/errorConsole.js'

export const getFixedSalarySetting = async (req, res) => {
  try {
    const { department } = req.query;
    if (!department) return res.status(400).json({ message: 'department query param required' });

    const setting = await prisma.fixedSalarySetting.findFirst({
      where: { department },
      orderBy: { createdAt: 'desc' },
      include: {
        createdBy: {
          select: { id: true, name: true, email: true }
        }
      }
    });

    if (!setting) return res.status(404).json({ message: 'No fixed salary setting found for department' });

    return res.status(200).json({ fixedSalarySetting: setting });
  } catch (err) {
    errorChecking(res, err);
  }
}
