;; Scientific Publishing
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-data-var paper-id-nonce uint u0)
(define-data-var total-published uint u0)
(define-map papers uint {
    author: principal, title: (string-ascii 150), abstract-hash: (string-ascii 64),
    status: (string-ascii 20), submitted-at: uint, published-at: (optional uint), citations: uint
})
(define-map peer-reviews { paper-id: uint, reviewer: principal } {
    rating: uint, comments-hash: (string-ascii 64), reviewed-at: uint
})
(define-map royalties principal uint)
(define-public (submit-paper (title (string-ascii 150)) (abstract-hash (string-ascii 64)))
    (let ((new-id (+ (var-get paper-id-nonce) u1)))
        (map-set papers new-id {
            author: tx-sender, title: title, abstract-hash: abstract-hash,
            status: "submitted", submitted-at: block-height, published-at: none, citations: u0
        })
        (var-set paper-id-nonce new-id)
        (ok new-id)
    )
)
(define-public (submit-review (paper-id uint) (rating uint) (comments-hash (string-ascii 64)))
    (begin
        (map-set peer-reviews { paper-id: paper-id, reviewer: tx-sender } {
            rating: rating, comments-hash: comments-hash, reviewed-at: block-height
        })
        (ok true)
    )
)
(define-public (publish-paper (paper-id uint))
    (let ((paper (unwrap! (map-get? papers paper-id) err-not-found)))
        (asserts! (is-eq tx-sender (get author paper)) err-unauthorized)
        (map-set papers paper-id (merge paper {
            status: "published", published-at: (some block-height)
        }))
        (var-set total-published (+ (var-get total-published) u1))
        (ok true)
    )
)
(define-public (cite-paper (paper-id uint))
    (let ((paper (unwrap! (map-get? papers paper-id) err-not-found))
          (author (get author paper))
          (author-royalties (default-to u0 (map-get? royalties author))))
        (map-set papers paper-id (merge paper { citations: (+ (get citations paper) u1) }))
        (map-set royalties author (+ author-royalties u1000))
        (ok true)
    )
)
(define-read-only (get-paper (paper-id uint)) (ok (map-get? papers paper-id)))
(define-read-only (get-review (paper-id uint) (reviewer principal)) (ok (map-get? peer-reviews { paper-id: paper-id, reviewer: reviewer })))
(define-read-only (get-royalties (author principal)) (ok (default-to u0 (map-get? royalties author))))
(define-read-only (get-total-published) (ok (var-get total-published)))
