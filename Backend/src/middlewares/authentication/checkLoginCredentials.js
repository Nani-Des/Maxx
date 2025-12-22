// Middleware to check the login credentials of Users

export const checkLogin = (req, res, next) => {
    const { email, password } = req.body

    if (!email || !password) {
        return res.status(400).json({
            message: "Please make sure both Password and Email fields are filled"
        })
    }

    next();
}