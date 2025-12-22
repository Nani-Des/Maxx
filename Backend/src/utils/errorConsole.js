// This file is just an error checker to be imported in files, that way I don't keep repeating it in files

export const errorChecking = (res, err, customMessage = 'Server error') => {
    console.error(err); // Log the full error for debugging

    res.status(500).json({
        message: customMessage,
        error: err.message
    });
};