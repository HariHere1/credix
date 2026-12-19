# What the CREDIX app can do

This guide describes the features built into the student app and the admin app.

## Student

- Register with a college email address.
- Wait for a faculty admin to approve the account.
- After approval, sign in and send a certificate as a PDF, JPG, or PNG file.
- Check whether a certificate is waiting for review, approved, corrected, or rejected.
- See awarded points and review comments.

## Advisor

- See students assigned to them and view their details.
- Open certificates sent by those students.
- Approve, correct, or reject a certificate and leave a reason.
- Award points only within the college's set activity rules and limits.

## Admin

An admin is a trusted faculty member who looks after accounts and app settings. For the pilot, one named faculty member is responsible; admin accounts should not be shared.

- See new student registrations and approve or reject them.
- Import an official class list from a CSV or Excel file.
- View accounts, certificate submissions, dashboard information, and change history.
- Review certificates for students within the admin's allowed area.
- Set the academic period dates and the activity names and point values.

A department admin manages one department. A super admin can manage all departments. Both are named accounts with individual credentials.

## Auditor

- View permitted account, submission, and change-history information.
- Cannot approve accounts, change settings, import a class list, or review certificates.

## Accounts waiting for approval

A new account cannot use student features until approved. If rejected, it stays unable to enter the app. The student must sign in again after approval.

## Features not active yet

- Certificates are not checked by an automatic document-reading service. An advisor or authorized admin must review each one.
- Points are not sent to an academic portal. The app can show that awards are waiting to be sent once a portal connection is set up.
- Announcements and system settings are not available yet.

## Important setup note

The student and admin apps are built to use the same Supabase project, which is where their shared account and certificate data lives. **Live sharing is not active in this project yet.** The project address and public key must be added to both app builds, and the database setup must be applied. Without that setup, the apps show demo data, and changes in one app do not appear in the other.
