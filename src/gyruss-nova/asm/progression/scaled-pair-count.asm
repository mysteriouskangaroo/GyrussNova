    LD B,A ; Zero selects one regular tick. Pairs enter at 4F1D with B=2.
    ASSERT $ == $4F1D
