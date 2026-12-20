#lang racket
(require redex/reduction-semantics)

(define-language LC
  ;; Terms: variables, abstractions, applications
  (e ::= x (λ (x) e) (e e))
  (x ::= variable-not-otherwise-mentioned)

  ;; Contexts: allow reduction anywhere, including under λ
  (C ::= hole (C e) (e C) (λ (x) C))

  #:binding-forms
  (λ (x) e #:refers-to x))

(define beta
  (reduction-relation
   LC
   #:domain e
   (--> (in-hole C ((λ (x) e_body) e_arg))
        (in-hole C (substitute e_body x e_arg))
        β)))

;; Is x free in a term? A λ binding x stops the search in its body.
(define-metafunction LC
  free-in? : x e -> boolean
  [(free-in? x x) #t]
  [(free-in? x x_other) #f]
  [(free-in? x (λ (x_bound) e_body))
   ,(and (not (equal? (term x) (term x_bound)))
         (term (free-in? x e_body)))]
  [(free-in? x (e_1 e_2))
   ,(or (term (free-in? x e_1))
        (term (free-in? x e_2)))])

(define eta
  (reduction-relation
   LC
   #:domain e
   ;; λx. (f x) → f, provided x is not free in f.
   (--> (in-hole C (λ (x) (e_fun x)))
        (in-hole C e_fun)
        (side-condition (not (term (free-in? x e_fun))))
        η)))

(define beta-eta (union-reduction-relations beta eta))

;; Normalize ((λx. x) y)
(apply-reduction-relation*
 beta
 (term ((λ (x) x) y)))
;; => '(y)

;; Normalize λx. (f x)
(apply-reduction-relation*
 eta
 (term (λ (x) (f x))))
;; => '(f)

;; Use both rules: λx. (((λy. y) f) x)
(apply-reduction-relation*
 beta-eta
 (term (λ (x) (((λ (y) y) f) x))))
;; => '(f)

(module+ test
  (test-->> beta (term ((λ (x) x) y)) (term y))
  (test-->> eta (term (λ (x) (f x))) (term f))
  ;; Contexts permit η-reduction under another λ.
  (test-->> eta
            #:equiv (λ (a b) (alpha-equivalent? LC a b))
            (term (λ (z) (λ (x) (f x))))
            (term (λ (z) f)))
  ;; A free occurrence of x in the function prevents η-reduction.
  (test-equal (apply-reduction-relation eta (term (λ (x) (x x)))) '())
  (test-equal (apply-reduction-relation eta (term (λ (x) ((f x) x)))) '())
  ;; Bound occurrences do not count as free occurrences.
  (test-equal (term (free-in? x (λ (x) x))) #f)
  (test-equal (term (free-in? x (λ (y) x))) #t)
  (test-->> beta-eta (term (λ (x) (((λ (y) y) f) x))) (term f))
  (test-results))
