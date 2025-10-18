# MusicLaunch Smart Contract

## Overview
MusicLaunch is a decentralized crowdfunding platform for independent musicians and artists to fund album production. Fans directly support their favorite artists while receiving transparency through track-based milestones.

## Features
- **Track-based Milestones**: Album production divided into individual track completions
- **Direct Artist Support**: Fans contribute directly to artists
- **Transparent Production**: All progress tracked on-chain
- **Fan Protection**: Automatic refunds if album isn't completed

## Key Functions

### `announce-album`
Announce a new album production campaign.

**Parameters:**
- `production-cost` (uint): Total STX needed for album production
- `track-milestones` (uint): Number of tracks on the album (1-10)
- `schedule` (uint): Production deadline in blocks (max 52,560 blocks ≈ 1 year)

**Returns:** Album ID

### `support-album`
Support an album production with STX.

**Parameters:**
- `album-id` (uint): ID of the album production
- `support` (uint): Amount of STX to contribute

### `finish-track`
Mark a track as completed (artist only).

**Parameters:**
- `album-id` (uint): ID of the album production

### `collect-production-funds`
Collect production funds after completing all tracks (artist only).

**Parameters:**
- `album-id` (uint): ID of the album production

### `withdraw-support`
Withdraw support if tracks aren't completed or production is stalled.

**Parameters:**
- `album-id` (uint): ID of the album production

## Album Production States
- `STATUS-RECORDING (1)`: Active production, accepting support
- `STATUS-LAUNCHED (2)`: All tracks complete, album launched
- `STATUS-WITHDRAWN (3)`: Support withdrawn/refunded
- `STATUS-STALLED (4)`: Production deadline expired

## Usage Example
```clarity
;; Announce new album with 8 tracks
(announce-album u150000 u8 u15000)

;; Fan supports the album
(support-album u0 u10000)

;; Artist completes tracks
(finish-track u0)

;; After all tracks, collect funds
(collect-production-funds u0)
```

## Typical Album Production Milestones
1. **Pre-production**: Song arrangements and planning
2. **Recording Sessions**: Laying down instrumental and vocal tracks
3. **Mixing**: Balancing levels and effects
4. **Mastering**: Final polish and loudness optimization
5. **Artwork & Packaging**: Visual materials
6. **Distribution Setup**: Preparing for release on platforms

## Error Codes
- `ERR_ALBUM_NOT_FOUND (500)`: Album production doesn't exist
- `ERR_NOT_ARTIST (503)`: Only the artist can perform this action
- `ERR_TRACKS_INCOMPLETE (504)`: All tracks must be completed
- `ERR_INVALID_PRODUCTION_COST (505)`: Production cost must be greater than 0
- `ERR_ALBUM_STALLED (510)`: Production deadline expired

## Use Cases
- **Independent Artists**: Fund album production without label deals
- **EP Releases**: Shorter projects with 3-5 tracks
- **Full Albums**: Complete album productions with 8-12 tracks
- **Singles Collections**: Multiple single releases
- **Remix Albums**: Remixes and special editions

## Fan Rewards
While the smart contract handles funding mechanics, artists typically offer:
- Early access to tracks
- Exclusive content and behind-the-scenes updates
- Digital downloads or physical copies
- Credits in album liner notes
- Special edition merchandise

## Security Features
- Only artist can mark tracks as complete and collect funds
- Fans can only withdraw their own support
- Deadline enforcement prevents indefinite production
- All fund transfers validated before execution

## Best Practices for Artists
- Set realistic production costs based on studio time and mixing/mastering
- Communicate regularly with supporters
- Complete tracks on schedule to maintain fan trust
- Consider offering rewards to supporters beyond the contract
- Set appropriate deadlines based on your production capability