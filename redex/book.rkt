#lang racket

(require redex/reduction-semantics)

(define-language bool-any-lang
  [B true
     false
     (V B B)]
  [C (V C B)
     (V B C)
     hole])

(define bool-any-red
   (reduction-relation
      bool-any-lang
      (--> (in-hole C (V true B))
           (in-hole C true)
           V-true)
      (--> (in-hole C (V false B))
           (in-hole C B)
           V-false)))
; =>
; (list
;  (match (list (bind 'B 'false) (bind 'C '(V true hole))))
;  (match (list (bind 'B '(V true false)) (bind 'C hole))))

; (define B1 (term true))
; (define B2 (term false))
; (define B3 (term (V true false)))
; (define B4 (term (V ,B1 ,B2)))
; (define B5 (term (V false ,B4)))

;; (traces bool-any-red
;;         (term (V (V true false) (V true true))))

;; Exercise 11.2
(define-language add-lang
  [A 0
     1
     2
     (+ A A A ...)]
  [C (+ C A A ...)
     (+ A A ... C A ...)
     hole])

(redex-match add-lang
             (in-hole C (+ 0 A))
             (term (+ 0 (+ 0 1 2))))

(redex-match add-lang
             (in-hole C (+ 0 A))
             (term (+ 1 (+ 0 2))))

;; Exercise 11.3
(define add-lang-red
  (reduction-relation
   add-lang
   (--> (in-hole C (+ 0 A))
        (in-hole C A)
        zero-add)
   (--> (in-hole C (+ A 0))
        (in-hole C A)
        add-zero)
   (--> (in-hole C (+ 0 A_1 A_2 A_3 ...))
        (in-hole C (+ A_1 A_2 A_3 ...))
        zero-add/many)
   (--> (in-hole C (+ A_first 0 A_second A_rest ...))
        (in-hole C (+ A_first A_second A_rest ...))
        add-zero/many)
   (--> (in-hole C (+ A_1 A_2 0 A_3 ...))
        (in-hole C (+ A_1 A_2 A_3 ...)))))

;; Exercise 11.4
;; (traces add-lang-red
;;         (term (+ (+ 0 1 2) (+ 2 1 0))))


(define-language iswim
  ((M N L K) X (λ X M) (M M) b (o2 M M) (o1 M))
  (o o1 o2)
  (o1 add1 sub1 iszero)
  (o2 + - * ^)
  (b number)
  ((V U W) b X (λ X M))
  (E hole (V E) (E M) (o V ... E M ...))
  ((X Y Z) variable-not-otherwise-mentioned))

(define-metafunction iswim
  [(δ (iszero 0)) (λ x (λ y x))]
  [(δ (iszero b)) (λ x (λ y y))]
  [(δ (add1 b)) ,(add1 (term b))]
  [(δ (sub1 b)) ,(sub1 (term b))]
  [(δ (+ b_1 b_2)) ,(+ (term b_1) (term b_2))]
  [(δ (- b_1 b_2)) ,(- (term b_1) (term b_2))]
  [(δ (* b_1 b_2)) ,(* (term b_1) (term b_2))]
  [(δ (^ b_1 b_2)) ,(expt (term b_1) (term b_2))])

(define-metafunction iswim
  ;; 1. X_1 bound, so don't continue in λ body
  [(subst (λ X_1 any_1) X_1 any_2)
   (λ X_1 any_1)]
  ;; 2. do capture avoiding substitution by generating a fresh name
  [(subst (λ X_1 any_1) X_2 any_2)
   (λ X_3
     (subst (subst-var any_1 X_1 X_3) X_2 any_2))
   (where X_3 ,(variable-not-in (term (X_2 any_1 any_2))
                                (term X_1)))]
  ;; 3. replace X_1 with any_1
  [(subst X_1 X_1 any_1) any_1]
  ;; the last two cases just recur on the tree structure of the term
  [(subst (any_2 ...) X_1 any_1)
   ((subst any_2 X_1 any_1) ...)]
  [(subst any_2 X_1 any_1) any_2])

(define-metafunction iswim
  [(subst-var (any_1 ...) variable_1 variable_2)
   ((subst-var any_1 variable_1 variable_2) ...)]
  [(subst-var variable_1 variable_1 variable_2) variable_2]
  [(subst-var any_1 variable_1 variable_2) any_1])

;; Exercise 12.3 Formulate the FV function for ISWIM
(define-metafunction iswim
  [(FV b) ,(list)]
  [(FV X) ,(list (term X))]
  [(FV (λ X M))
   ,(remove* (list (term X)) (term (FV M)))]
  [(FV (M N))
   ,(remove-duplicates
     (append (term (FV M)) (term (FV N))))]
  [(FV (o M ...))
   ,(remove-duplicates
     (append* (term ((FV M) ...))))])

(module+ test
  (test-equal (term (FV 42)) '())
  (test-equal (term (FV x)) '(x))
  (test-equal (term (FV (λ x x))) '())
  (test-equal (term (FV (λ x y))) '(y))
  (test-equal (term (FV (λ x (λ y (x (y z)))))) '(z))
  (test-equal (term (FV ((λ x (λ x x)) x))) '(x))
  (test-equal (sort (term (FV ((x y) x))) symbol<?) '(x y))
  (test-equal (term (FV (add1 x))) '(x))
  (test-equal (sort (term (FV (+ x (* x y)))) symbol<?) '(x y))
  (test-results))


(define iswim-red
  (reduction-relation
   iswim
   (--> (in-hole E ((λ X M) V))
        (in-hole E (subst M X V))
        βv)
   (--> (in-hole E (o b ...))
        (in-hole E (δ (o b ...)))
        δ)))

(define iswim-standard
  (reduction-relation
   iswim
   (v ((λ X M) V) (subst M X V) βv)
   (v (o b ...) (δ (o b ...)) δ)
   with
   [(--> (in-hole E A) (in-hole E B)) (v A B)]))


(module+ main
  (require (only-in redex traces))
  (traces iswim-red
          (term ((λ y (y y)) (λ x (x x))))))


