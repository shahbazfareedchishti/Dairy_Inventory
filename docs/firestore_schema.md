# Firestore Schema (Auth + Roles)

This app now uses Firebase Authentication and role documents in Firestore.

## Required collections

- `users/{uid}`
  - `uid`: string
  - `name`: string
  - `email`: string
  - `role`: `owner | servant` (or `admin` for compatibility)
  - `active`: bool
  - `createdAt`: timestamp
  - `createdBy`: uid? (for servant accounts created by owner)

## Optional domain collections (for production data storage)

- `farms/{farmId}/cattleGroups/{cattleGroupId}`
- `farms/{farmId}/feedItems/{feedItemId}`
- `farms/{farmId}/clients/{clientId}`
- `farms/{farmId}/feedLogs/{feedLogId}`
- `farms/{farmId}/milkLogs/{milkLogId}`

## Role behavior

- Owner/Admin:
  - can access setup and reports
  - can create servant login accounts
- Servant:
  - can only enter daily feed/milk logs
  - cannot access setup or reports

## Cloud Function

Deploy `createServantAccount` from `functions/src/index.ts`.

It enforces:

- caller must be authenticated
- caller must have `users/{uid}.role` as `owner` or `admin`
- created user gets role `servant`

## First owner bootstrap

Create first owner manually once:

1. Create user in Firebase Auth console.
2. Create matching Firestore doc at `users/{uid}` with:
   - `role: "owner"`
   - `active: true`
   - `name`, `email`

After this, owner can create servant accounts from app setup screen.
