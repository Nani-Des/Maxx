// Controller to manage pricing settings, allowing managers to set and retrieve price configurations

import prisma from "../../../config/prisma.js";


export const setPriceSetting = async (req, res) => {
    try {
        // Get the the input of pricing data
        const {
            pricePerBag,
            commissionPerBag,
            driverShare,
            assistantShare,
            baggerRatePer100,
            commissionBagger,
        } = req.body;

        // Creating it as an entry into the database
        const setting = await prisma.priceSetting.create({
            data: {
                pricePerBag,
                commissionPerBag,
                driverShare,
                assistantShare,
                baggerRatePer100,
                commissionBagger,
            }
        })

        // Success message upon completion
        res.status(201).json({
            message: 'Price Setting saved successfully',
            data: setting,
        });

    } catch (err) {
        // Error message upon failure
        console.error('Error setting price: ', err);
        res.status(500).json({
            message: 'Server error saving price setting',
            error: err.message
        })
    }
}

export const getLatestPriceSetting = async (req, res) => {
    // Retrieve the most recent price setting
    try{
        // Finds the price setting with the latest effective date.
        const setting = await prisma.priceSetting.findFirst({
            orderBy: {effectiveDate: 'desc'},
        });
        // Error message in case there is no message found
        if (!setting) {
            return res.status(404).json({
                message: 'No price setting found'
            })
        }

        // Upon success
        res.status(200).json(setting);
    } catch (err){
        // If there is an error...
        console.error('Error fetching price setting: ', err);
        res.status(500).json({
            message: 'Server error fetching price setting',
            error: err.message
        })
    }
};

