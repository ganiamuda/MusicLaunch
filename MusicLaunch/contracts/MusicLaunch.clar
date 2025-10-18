;; MusicLaunch Smart Contract - Music Album Production Funding

;; Define album production status
(define-constant STATUS-RECORDING u1)
(define-constant STATUS-LAUNCHED u2)
(define-constant STATUS-WITHDRAWN u3)
(define-constant STATUS-STALLED u4)

;; Error constants
(define-constant ERR_ALBUM_NOT_FOUND (err u500))
(define-constant ERR_ALBUM_FUNDED (err u501))
(define-constant ERR_ALBUM_FAILED (err u502))
(define-constant ERR_NOT_ARTIST (err u503))
(define-constant ERR_TRACKS_INCOMPLETE (err u504))
(define-constant ERR_INVALID_PRODUCTION_COST (err u505))
(define-constant ERR_INVALID_TRACKS (err u506))
(define-constant ERR_INVALID_SUPPORT (err u507))
(define-constant ERR_INVALID_ALBUM_ID (err u508))
(define-constant ERR_INVALID_STATUS (err u509))
(define-constant ERR_ALBUM_STALLED (err u510))
(define-constant ERR_INVALID_SCHEDULE (err u511))

(define-map album-productions 
    uint 
    {
        artist: principal, 
        production-cost: uint, 
        support-raised: uint, 
        track-milestones: uint, 
        tracks-completed: uint,
        status: uint,
        withdrawn: bool,
        release-window: uint
    })

(define-map fan-support 
    {
        album-id: uint, 
        fan: principal
    } 
    uint)

(define-data-var album-counter uint u0)

;; Validation helper functions
(define-private (is-valid-production-cost (cost uint))
    (> cost u0))

(define-private (is-valid-tracks (tracks uint))
    (and (> tracks u0) (<= tracks u10)))

(define-private (is-valid-schedule (schedule uint))
    (and 
        (> schedule u0)
        (<= schedule u52560)
    ))

(define-private (is-valid-album-id (album-id uint))
    (< album-id (var-get album-counter)))

(define-private (is-recording (album uint))
    (let ((album-data (unwrap! (map-get? album-productions album) false)))
        (is-eq (get status album-data) STATUS-RECORDING)))

(define-private (is-stalled (album uint))
    (let ((album-data (unwrap! (map-get? album-productions album) false)))
        (and (is-eq (get status album-data) STATUS-RECORDING)
             (>= block-height (get release-window album-data)))))

(define-public (announce-album (production-cost uint) (track-milestones uint) (schedule uint))
    (begin
        (asserts! (is-valid-production-cost production-cost) ERR_INVALID_PRODUCTION_COST)
        (asserts! (is-valid-tracks track-milestones) ERR_INVALID_TRACKS)
        (asserts! (is-valid-schedule schedule) ERR_INVALID_SCHEDULE)
        (let ((id (var-get album-counter)))
            (map-set album-productions id {
                artist: tx-sender, 
                production-cost: production-cost, 
                support-raised: u0, 
                track-milestones: track-milestones, 
                tracks-completed: u0,
                status: STATUS-RECORDING,
                withdrawn: false,
                release-window: (+ block-height schedule)
            })
            (var-set album-counter (+ id u1))
            (ok id)
        )
    )
)

(define-public (support-album (album-id uint) (support uint))
    (begin
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM_ID)
        (asserts! (> support u0) ERR_INVALID_SUPPORT)
        (asserts! (is-recording album-id) ERR_INVALID_STATUS)
        (asserts! (not (is-stalled album-id)) ERR_ALBUM_STALLED)
        (let ((album (unwrap! (map-get? album-productions album-id) ERR_ALBUM_NOT_FOUND)))
            (let ((support-raised (get support-raised album)))
                (if (< support-raised (get production-cost album))
                    (let ((new-support (+ support-raised support)))
                        (begin
                            (try! (stx-transfer? support tx-sender (get artist album)))
                            (map-set album-productions album-id (merge album {support-raised: new-support}))
                            (map-set fan-support {album-id: album-id, fan: tx-sender} support)
                            (ok true)
                        ))
                    (ok false)
                )
            )
        )
    )
)

(define-public (finish-track (album-id uint))
    (begin
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM_ID)
        (asserts! (is-recording album-id) ERR_INVALID_STATUS)
        (asserts! (not (is-stalled album-id)) ERR_ALBUM_STALLED)
        (let ((album (unwrap! (map-get? album-productions album-id) ERR_ALBUM_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get artist album)) ERR_NOT_ARTIST)
            (let ((tracks-completed (get tracks-completed album))
                  (track-milestones (get track-milestones album)))
                (if (< tracks-completed track-milestones)
                    (let ((new-tracks-completed (+ tracks-completed u1)))
                        (map-set album-productions album-id 
                            (merge album {
                                tracks-completed: new-tracks-completed,
                                status: (if (is-eq new-tracks-completed track-milestones) 
                                            STATUS-LAUNCHED 
                                            STATUS-RECORDING)
                            }))
                        (ok true))
                    ERR_TRACKS_INCOMPLETE
                )
            )
        )
    )
)

(define-public (collect-production-funds (album-id uint))
    (begin
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM_ID)
        (asserts! (not (is-stalled album-id)) ERR_ALBUM_STALLED)
        (let ((album (unwrap! (map-get? album-productions album-id) ERR_ALBUM_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get artist album)) ERR_NOT_ARTIST)
            (asserts! (is-eq (get status album) STATUS-LAUNCHED) ERR_TRACKS_INCOMPLETE)
            (let ((tracks-completed (get tracks-completed album))
                  (production-cost (get production-cost album))
                  (support-raised (get support-raised album)))
                (if (>= support-raised production-cost)
                    (begin
                        (try! (stx-transfer? 
                            (* (/ tracks-completed (get track-milestones album)) support-raised) 
                            (get artist album) 
                            tx-sender))
                        (ok true))
                    (ok false)
                )
            )
        )
    )
)

(define-private (process-fan-refund (album-id uint))
    (let ((album (unwrap! (map-get? album-productions album-id) ERR_ALBUM_NOT_FOUND)))
        (if (or (< (get tracks-completed album) (get track-milestones album))
                (is-stalled album-id))
            (let ((support (unwrap! (map-get? fan-support {album-id: album-id, fan: tx-sender}) ERR_ALBUM_FAILED)))
                (begin
                    (try! (stx-transfer? support (get artist album) tx-sender))
                    (map-set album-productions album-id 
                        (merge album {
                            status: STATUS-WITHDRAWN,
                            withdrawn: true
                        }))
                    (ok true))
            )
            (ok false)
        )
    )
)

(define-public (withdraw-support (album-id uint))
    (begin
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM_ID)
        (let ((album (unwrap! (map-get? album-productions album-id) ERR_ALBUM_NOT_FOUND)))
            (if (is-eq (get status album) STATUS-RECORDING)
                (process-fan-refund album-id)
                ERR_INVALID_STATUS
            )
        )
    )
)