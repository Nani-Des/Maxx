// Middleware to validate Customer Registration details

export const validateCustomerRegister = (req, res, next) => {
    const { name, email, password, phone, address } = req.body;

    //Check for missing fields
    if (!name || !email|| !password|| !phone|| !address){
        return res.status(400).json({
            message: "Please Make sure you have typed the Name, Email, Password, Phone Number and Address"
        })
    }

    next();
}