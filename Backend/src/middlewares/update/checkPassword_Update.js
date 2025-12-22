// Check the Password length
// Only for the update

export const passwordLength = async (req, res, next) => {
    const {password} = req.body

    if (password && password.length < 6) {
        return res.status(400).json({
            message: "Please make sure to enter at least 6 characters"
        })
    }
    next();
}
