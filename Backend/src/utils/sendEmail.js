// 

import nodemailer from 'nodemailer';

export async function sendOtpEmail(toEmail, otp, provider = 'gmail') {
    // Creating the email transporter
    let transporter;

    if (provider === 'gmail'){
        transporter = nodemailer.createTransport({
            service: 'gmail',
            auth: {
                user: process.env.GMAIL_USER,
                pass: process.env.GMAIL_PASS,
            },
        });
    } 
    // else if ( provider === 'yahoo') {
    //     transporter = nodemailer.createTransport({
    //         host: 'smtp.mail.yahoo.com',
    //         port: 465,
    //         secure: true,
    //         auth: {
    //             user: process.env.YAHOO_USER,
    //             pass: process.env.YAHOO_PASS,
    //         }
    //     })
    // } 
    else {
        throw new Error(`Unsupported email provider: ${provider}`);
    }
    

    // Send the email
    await transporter.sendMail({
        from: `"MAXX Natural Mineral Water" <${provider === 'gmail' }>`,
        to: toEmail,
        subject: 'Your OTP code for password reset',
        text: `Your password reset OTP is ${otp}. It expires in 10 minutes.`
    });
}

