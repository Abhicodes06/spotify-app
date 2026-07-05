# Firebase seed guide (SoundWave sample app)

Your Flutter code expects:

- **`adminStats`**: one document ID **`global`** (`lib/core/constants/collections.dart`).
- **`appSettings`**: one document ID **`config`** (created automatically the first time you publish from Admin → Ambient configuration, or add it manually).

## Make a curator (admin)

1. Create a Firebase Auth user normally (sign up inside the app, or manually in Firebase Console → Authentication → Add user).
2. In Firestore, open collection **`users`**, edit the Auth user’s UID document, set:
   - `role`: **`"admin"`** (string).
   - `isBlocked`: **`false`**.
3. Re-open the app. The Profile screen exposes **Administrative cockpit** and the curator dashboard tiles.

Existing listeners stay `role: "user"` unless you elevate them manually.

## Add songs

Either use **Admin → Song catalogue editor** (recommended), or paste with the Firebase console:

Document path: **`songs/{autoId}`**

```json
{
  "title": "Sample Loop",
  "artistName": "Studio North",
  "audioUrl": "https://YOUR-CDN/track.mp3",
  "coverImageUrl": "https://YOUR-CDN/album-cover.jpg",
  "duration": 210,
  "language": "Chill",
  "isActive": true,
  "isPremium": false,
  "playCount": 0,
  "uploadedBy": "manual-seed-or-admin-uid",
  "createdAt": { ".sv": "timestamp" }
}
```

**Where URLs go:**

- Paste real streaming/audio URLs into **`audioUrl`** (Firebase Storage HTTPS download URLs, Bunny.net, CDN, …).
- Paste hosted artwork HTTPS URLs into **`coverImageUrl`**.
- **`duration`** is stored in **whole seconds**. The Dart model normalizes playback time to milliseconds for the slider.

Deactivate instead of deleting: set `"isActive": false`.

## Add categories

**Admin → Category mood boards** or Firestore **`categories/{autoId}`**:

```json
{
  "name": "Chill",
  "imageUrl": "https://YOUR-CDN/mood-cover.jpg",
  "isActive": true,
  "createdAt": { ".sv": "timestamp" }
}
```

The Explore cards match songs where **`song.language`** (lowercased) equals **`category.name`** (lowercased). Align those strings when naming moods/languages.

## Liked tracks & playlists (optional automation)

The app deterministically IDs liked rows as **`likedSongs/{userId_songId}`** for easier upserts. You can manually add documents with `{ userId, songId, likedAt }` plus that ID convention to avoid duplicates.

Playlist documents live under **`playlists`** with `songIds: []` string IDs.

## Google Sign-In checklist (Android)

1. Add **SHA‑1 / SHA‑256** for your Android app in Firebase Console.
2. Download `google-services.json` into **`android/app/`** (`flutterfire configure` does this for you).

## Operational notes

- **Recount stats** triggers Firestore **`count()`** aggregations (`recomputeStatsFromDb`). Older projects may prompt you to upgrade billing / enable aggregates – if that fails in your environment, set `adminStats/global` totals manually instead.
- The client filters **inactive** tracks out of playback; admins can temporarily hide mixes with `isActive: false`.
