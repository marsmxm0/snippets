#lang racket

(require redex/reduction-semantics)

(define-language λ-calculus
  (M N L ::= X (λ X M) (M N))
  (C     ::= hole (λ X C) (C M) (M C))
  (X Y Z ::= variable-not-otherwise-mentioned))


(define-metafunction λ-calculus
  [(FV X) (X)]
  [(FV (λ X M))
   ,(remove* (list (term X)) (term (FV M)))]
  [(FV (M N))
   ,(remove-duplicates
     (append (term (FV M)) (term (FV N))))])

(module+ test
  (test-equal (term (FV x)) '(x))
  (test-equal (term (FV (x (y x)))) '(x y))
  (test-equal (term (FV (λ x (x y)))) '(y))
  (test-equal (term (FV (z (λ z z)))) '(z))
  (test-equal (term (FV ((λ x (x (y z))) (λ y (y (x z)))))) '(y z x))
  (test-results))


(define-metafunction λ-calculus
  [(BV X) ()]
  [(BV (λ X M))
   ,(cons (term X) (term (BV M)))]
  [(BV (M N))
   ,(remove-duplicates
     (append (term (BV M)) (term (BV N))))])

(module+ test
  (test-equal (term (BV x)) '())
  (test-equal (term (BV (x (y x)))) '())
  (test-equal (term (BV (λ x (x y)))) '(x))
  (test-equal (term (BV (z (λ z z)))) '(z))
  (test-equal (term (BV ((λ x (x (y z))) (λ y (y (x z)))))) '(x y))
  (test-equal (term (BV (λ x (λ y (x y))))) '(x y))
  (test-results))


;; (define-metafunction λ-calculus
;;   [(subst X X M) M]
;;   [(subst X Y M) X]
;;   [(subst (λ X M) X N) (λ X M)]
;;   [(subst (λ X M) Y N)
;;    (λ Z
;;      (subst (subst M X Z) Y N))
;;    (where Z ,(variable-not-in (term (Y M N))
;;                               (term X)))]
;;   [(subst (M N) X L) ((subst M X L) (subst N X L))])

(define-metafunction λ-calculus
  [(subst X X M) M]
  [(subst X Y M) X]
  [(subst (λ X M) Y N)
   (λ X M)
   (side-condition (not (member (term Y) (term (FV (λ X M))))))]
  [(subst (λ X M) Y N)
   (λ X (subst M Y N))
   (side-condition (not (member (term X) (term (FV N)))))]
  [(subst (λ X M) Y N)
   (λ Z (subst (subst M X Z) Y N))
   (where Z ,(variable-not-in (term (Y M N))
                              (term X)))]
  [(subst (M N) X L) ((subst M X L) (subst N X L))])

(module+ test
  (test-equal (term (subst x x (λ y y)))
              (term (λ y y)))
  (test-equal (term (subst x y (λ y y)))
              (term x))
  (test-equal (term (subst (λ x x) x (λ y y)))
              (term (λ x x)))
  (test-equal (term (subst (λ y (x y)) x (λ y y)))
              (term (λ y ((λ y y) y))))
  (test-equal (term (subst (λ y (x y)) x (λ x y)))
              (term (λ y1 ((λ x y) y1))))
  (test-results))


(define λ-βη-red
  (reduction-relation
   λ-calculus
   (n ((λ X M) N) (subst M X N) βn)
   (n (λ X (M X))
      M
      (side-condition (not (member (term X) (term (FV M)))))
      ηn)
   with
   [(--> (in-hole C A) (in-hole C B)) (n A B)]))


(module+ main
  (require (only-in redex/gui traces))
  (traces λ-βη-red
          (term ((λ x ((λ z z) x)) (λ x x)))))
