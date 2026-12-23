#lang racket

(require redex
         (only-in "iswim.rkt" iswim iswim-red))


(define-extended-language e-iswim
  iswim
  (M ....
     (err b))
  (o2 ....
      /))


(define-language e-iswim-full
  ((M N L K) X (λ X M) (M M) b (o2 M M) (o1 M) (err b))
  (o o1 o2)
  (o1 add1 sub1 iszero)
  (o2 + - * ^ /)
  (b number)
  ((V U W) b X (λ X M))
  (E hole (V E) (E M) (o V ... E M ...))
  ((X Y Z) variable-not-otherwise-mentioned))

(redex-match e-iswim
             V
             (term
              (λ x (/ 1 x))))

(redex-match iswim
             V
             (term (λ x (/ 1 x))))


(define-metafunction e-iswim
  [(δ/ (/ b 0)) (err 0)]
  [(δ/ (/ b_1 b_2)) ,(/ (term b_1) (term b_2))]
  [(δ/ (o V ...)) (δ (o V ...))])


(define e-iswim-red-first-try
  (extend-reduction-relation
   iswim-red
   e-iswim
   (--> (in-hole E (o b ...))
        (in-hole E (δ/ (o b ...)))
        δ)
   (--> (in-hole E (o b ... (λ X M) V ...))
        (in-hole E (err ,(add1 (length (term (b ...))))))
        δerr1)
   (--> (in-hole E (b V))
        (in-hole E (err b))
        δerr2)
   (--> (in-hole E (err b))
        (err b)
        err)))

(traces e-iswim-red-first-try
        (term
         (/ ((λ x (/ 1 x)) 7)
            2)))

(traces e-iswim-red-first-try
        (term
         (/ ((λ x (+ (/ 1 x) (err 2)))
             7)
            2)))


(define e-iswim-red
  (extend-reduction-relation
   iswim-red
   e-iswim
   (--> (in-hole E (o b ...))
        (in-hole E (δ/ (o b ...)))
        δ)
   (--> (in-hole E (o b ... (λ X M) V ...))
        (in-hole E (err ,(add1 (length (term (b ...))))))
        δerr1)
   (--> (in-hole E (b V))
        (in-hole E (err b))
        δerr2)
   (--> (in-hole E (err b))
        (err b)
        err
        (side-condition
         (not (equal? (term hole) (term E)))))))

(traces e-iswim-red
        (term
         (/ ((λ x (+ (/ 1 x) (err 2)))
             7)
            2)))


(define e-iswim-red2
  (reduction-relation
   e-iswim
   (ε ((λ X M) V) (subst M X V) βv)
   (ε (o b ...) (δ/ (o b ...)) δ)
   (ε (o b ... (λ X M) V ...)
      (err ,(add1 (length (term (b ...)))))
      δerr1)
   (ε (b V) (err b) δerr2)
   (--> (in-hole E (err b))
        (err b)
        (side-condition
         (not (equal? (term E) (term hole)))))
   with
   [(--> (in-hole E A) (in-hole E B)) (ε A B)]))

