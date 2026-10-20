# Home loading and local cache

Successful sign-in opens Home directly. Home renders its existing skeletons
while passcode/profile checks resolve. The router still enforces passcode unlock,
passcode setup and email verification; dashboard data is not read or displayed
until those gates are satisfied.

HomeCache stores a versioned snapshot in the existing device OfflineCache,
keyed by the authenticated user ID. It contains the displayed profile, wallet
balance, recent transactions and card spend summary. Home restores that user's
snapshot while requesting all four sections concurrently. With no snapshot it
keeps the Home skeletons until the requests finish. After all requests settle,
it replaces the displayed state together and saves the updated snapshot.

An endpoint failure preserves the previous section; an entirely offline refresh
preserves cached Home. Unreadable or unavailable local storage does not prevent
live loading. Returning to the Home tab and pull-to-refresh both reload the feed.
Account switches clear the previous in-memory state before loading another user;
late responses from superseded requests cannot overwrite the active dashboard.
