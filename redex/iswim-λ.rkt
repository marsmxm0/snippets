#lang racket

(require redex)

(define-language λ-calculus
  ((M N L) X (λX.M) (M M))
  ((X Y Z) variable-not-otherwise-mentioned))
