// Middleware to ensure the details of the registration of Employees


export const validateEmployees = (req, res, next) => {
    const {name, email, password, phone, department, salary  } = req.body;

    if (!name || !email || !password || !phone || !department ) {
        return res.status(400).json({
            message: "Please ensure that Name, Password, Phone Number, and Department Fields are filled"
        })
    }
        
    next();
}
