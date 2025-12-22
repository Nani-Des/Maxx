// Middleware to check for the Password length, if Phone is a number as well as between 7-15 digits and if the emails are only gmail and yahoo mail
// Only for the registration

export const checkPasswordNumber = (req, res, next) => {
    const { password, phone, email } = req.body;
    // Check for password length
    if (!password || password.length < 6){
        return res.status(400).json(
            {message: "Password must be at least 6 Characters long"}
        )
    }

    // Checks to make sure the phone number is a number
    if ( !phone || isNaN(phone)){
        return res.status(400).json({
            message: "Make sure the Phone number is a number"
        })
    }
    
    //‼️====================
    //===Email validation===
    //======================
    // Starts with one or more characters, dot or dash,, has a '@gmail' or '@yahoo' after that, and finally end with characters between 2 to 4
    const regex = /^[\w.-]+@(gmail|yahoo)\.[\w-]{2,5}$/;
    if (!regex.test(email)){
        return res.status(400).json({
            message: "Only Gmails and Yahoo mails are allowed"
        })
    }

    // Checks if the phone number is of a valid format
    /**
     *  ^ — Start of the string.
        \+? — Matches an optional plus sign (+). The ? means “zero or one” occurrence.
        \d{7,15} — Matches between 7 and 15 digits (\d is any digit, {7,15} means at least 7 and at most 15).
        $ — End of the string.
     */
    const phoneRegex = /^\+?\d{7,15}$/; // Allows optional + and 7-15 digits
    if (!phoneRegex.test(phone)) {
        return res.status(400).json({ message: 'Invalid phone number format' });
    }

    next()
}