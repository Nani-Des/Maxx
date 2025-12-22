// This Middleware ensures that a field is not left as empty deliberately

export default function validateUpdate(req, res, next){
    const { name, email, password, department, phone, address} = req.body

    const errors = [] // Array to collect all the errors

    if ( name !== undefined && name.trim() === ""){
        errors.push("Name Field cannot be empty");
    }
    
    if ( email !== undefined && email.trim() === ""){
        errors.push("Email Field cannot be empty");
    }

    if ( password !== undefined && password.trim() === ""){
        errors.push("Password Field cannot be empty");
    }

    if ( address !== undefined && address.trim() === ""){
        errors.push("Address Field cannot be empty");
    }

    if ( phone !== undefined && phone.trim() === ""){
        errors.push("Phone Number Field cannot be empty");
    }

    if ( department !== undefined && department.trim() === ""){
        errors.push("Department Field cannot be empty");
    }
    
    if (errors.length > 0) {
        res.status(400).json({
            message: 'Validation Errors: ', errors})
    }

    next();

} 
