#lang racket

(require redex)


(define-language iswim-error
  ((M N L K) X (λ X M) (M M) b (o2 M M) (o1 M) err)
  (o o1 o2)
  (o1 add1 sub1 iszero)
  (o2 + - * ^)
  (b number)
  ((V U W) b X (λ X M))
  (E hole (V E) (E M) (o V ... E M ...))
  ((X Y Z) variable-not-otherwise-mentioned)
  (err (error label))
  (label b variable))
