// This middleware checks to see if the route does not exist

const notFound = (req, res, next) => {
    res.status(404).json({ message: "Invalid Route. This endpoint does not exist"})
}

export default notFound