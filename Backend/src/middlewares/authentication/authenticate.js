//Middleware to protect routes and check if the user is authenticated

import jwt from 'jsonwebtoken'

const authenticate = (req, res, next) => {
    // Get the token from the 'Authorization' header in the request
    const authHeader = req.headers.authorization;

    // If no token is found, return unauthorized
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return res.status(401).json({
            message: 'Access denied. No token Produced'
        })
    }
    
    // Extract the token string from the header (format would be "Bearer <token>")
    const token = authHeader.split(' ')[1];
    
    // Check for accidental double quotes when getting the token
    if (token.startsWith(' " ') || token.endsWith(' " ')) {
        return res.status.json({
            message: "Malformed Token. Please remove the quotes around the token"
        })
    }

    try {
        // Verify the token using the secret key (which is in my environmental variable)
        const decoded = jwt.verify(token, process.env.JWT_SECRET);

        // Attach the decoded user info (which was the userId and the role) to the request object of the user
        req.user = decoded;

        next();
    } catch (err) {
        console.log(err);
        res.status(403).json({
            message: "Invalid or Expired token"
        })
    }

}

export default authenticate;