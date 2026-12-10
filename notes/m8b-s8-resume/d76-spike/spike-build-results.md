# spike-build results (27.0 = iPhone 18 Pro iOS 27.0, 17.5 = iPhone 15 Pro, Debug, simctl launch, load < 10 at every run; one run per cell)

Columns: magnified frames the checker saw, frames whose q = contentsScale / (native x on-screen scale) differs from 1 by more than 0.2 % / 2 %,
and the number of the effect evaluations made while the ledger was armed, on the main thread / off it (the async renderer).
off = D69 (-ZTronForceRasterDensityOff), E = today's engine, A = async engine (layers found again after the probe left), APK = A + probes stay out
+ reset observer (beyond the delta). Scenarios: see spike-build.md. A and APK numbers for 27.0 p are the FINAL sha (final27r); off / E from final27p (same day).

## 27.0 preferred, final sha (A, APK: final27r; off, E: final27p)
lane scenario cfg | magFrames stale>0.2% stale>2% | armed evals main/off
27p pn    off  |  180  178  166 | -/-
27p pn    E    |  185    0    0 | -/-
27p pn    A    |  185  183  171 | 1/118
27p pn    APK  |  177  175  163 | 1/118
27p pf    off  |   97   97   94 | -/-
27p pf    E    |   96    0    0 | -/-
27p pf    A    |   99   99   96 | 1/34
27p pf    APK  |   95   95   92 | 1/34
27p pL    off  |  184  182  170 | -/-
27p pL    E    |  182    0    0 | -/-
27p pL    A    |  180  178  166 | 1/118
27p pL    APK  |  184  182  170 | 1/118
27p fin   off  |  186  186  180 | -/-
27p fin   E    |  185    0    0 | -/-
27p fin   A    |  188   65   63 | 58/69
27p fin   APK  |  187   63   61 | 60/69
27p ref   off  |  246  245  239 | -/-
27p ref   E    |  244    0    0 | -/-
27p ref   A    |  247  246  240 | 1/58
27p ref   APK  |  241  240  234 | 1/58
27p app   off  |  366  364  352 | -/-
27p app   E    |  367    0    0 | -/-
27p app   A    |  376  374  362 | 124/0
27p app   APK  |  363  361  349 | 124/0
27p tick  off  |  375  373  361 | -/-
27p tick  E    |  372    0    0 | -/-
27p tick  A    |  374  243  242 | 128/0
27p tick  APK  |  372  370  358 | 131/0
27p mrp   off  |  146  145  138 | -/-
27p mrp   E    |  151    0    0 | -/-
27p mrp   A    |  153  152  145 | 1/87
27p mrp   APK  |  155  154  147 | 1/87
27p mrs   off  |  243  242  236 | -/-
27p mrs   E    |  249    0    0 | -/-
27p mrs   A    |  239    1    0 | 1/87
27p mrs   APK  |  246    0    0 | 0/87
27p pn    A    |  182    0    0 | 0/118
27p pn    APK  |  179    0    0 | 0/118
27p pf    A    |   97    1    0 | 0/34
27p pf    APK  |   94    0    0 | 0/34
27p pL    A    |  185    0    0 | 0/118
27p pL    APK  |  185    0    0 | 0/118
27p fin   A    |  186    3    3 | 57/69
27p fin   APK  |  185    2    2 | 59/69
27p ref   A    |  247    1    0 | 0/58
27p ref   APK  |  242    0    0 | 0/58
27p app   A    |  377  191  191 | 121/0
27p app   APK  |  361  143  143 | 125/0
27p tick  A    |  358  229  228 | 130/0
27p tick  APK  |  371    0    0 | 130/0
27p mrp   A    |  152    0    0 | 0/87
27p mrp   APK  |  154    0    0 | 0/87
27p mrs   A    |  235    2    2 | 0/87
27p mrs   APK  |  252    0    0 | 0/86
27p rest  A    |    0    0    0 | 0/0
27p rest  APK  |    0    0    0 | 0/0


## 17.5 (pre-final build of A: the lane was deleted before the final sha; the ledger code differs only in the return-to-rest report and the watchdog)
lane scenario cfg | magFrames stale>0.2% stale>2% | armed evals main/off
175   pn    off  |  185  183  171 | -/-
175   pn    E    |  185    0    0 | -/-
175   pn    A    |  185    0    0 | 1/120
175   pf    off  |  100  100   96 | -/-
175   pf    E    |  100    0    0 | -/-
175   pf    A    |  100    1    0 | 1/36
175   pL    off  |  185  183  171 | -/-
175   pL    E    |  185    0    0 | -/-
175   pL    A    |  185    0    0 | 0/120
175   fin   off  |  190  190  184 | -/-
175   fin   E    |  189    0    0 | -/-
175   fin   A    |  189    2    2 | 58/72
175   ref   off  |  249  247  241 | -/-
175   ref   E    |  248    0    0 | -/-
175   ref   A    |  248    0    0 | 1/60
175   app   off  |  377  375  363 | -/-
175   app   E    |  377    0    0 | -/-
175   app   A    |  377  191  191 | 122/0
175   tick  off  |  377  375  363 | -/-
175   tick  E    |  377    0    0 | -/-
175   tick  A    |  377  248  247 | 125/0
175   mrp   off  |  153  152  145 | -/-
175   mrp   E    |  153    0    0 | -/-
175   mrp   A    |  153    0    0 | 1/89
175   mrs   off  |  253  252  245 | -/-
175   mrs   E    |  254    0    0 | -/-
175   mrs   A    |  253    1    0 | 1/85
175   rest  off  |    0    0    0 | -/-
175   rest  E    |    0    0    0 | -/-
175   rest  A    |    0    0    0 | 0/0


## 27.0 forced (-ZTronForceAllFallbacks): never off main
lane scenario cfg | magFrames stale>0.2% stale>2% | armed evals main/off
27f   pn    off  |  183  181  169 | -/-
27f   pn    E    |  180    0    0 | -/-
27f   pn    A    |  185    0    0 | 120/0
27f   pn    APK  |  183    0    0 | 120/0
27f   pf    off  |   97   97   93 | -/-
27f   pf    E    |   99    0    0 | -/-
27f   pf    A    |  100    1    0 | 36/0
27f   pf    APK  |  100    0    0 | 36/0
27f   fin   off  |  188  188  182 | -/-
27f   fin   E    |  189    0    0 | -/-
27f   fin   A    |  189    3    3 | 129/0
27f   fin   APK  |  189    1    1 | 131/0
27f   ref   off  |  248  246  240 | -/-
27f   ref   E    |  247    0    0 | -/-
27f   ref   A    |  251    0    0 | 60/0
27f   ref   APK  |  241    0    0 | 60/0
27f   tick  off  |  365  363  351 | -/-
27f   tick  E    |  377    0    0 | -/-
27f   tick  A    |  376  247  246 | 127/0
27f   tick  APK  |  369    0    0 | 130/0
27f   mrp   off  |  155  154  147 | -/-
27f   mrp   E    |  151    0    0 | -/-
27f   mrp   A    |  150    0    0 | 90/0
27f   mrp   APK  |  150    0    0 | 90/0
27f   mrs   off  |  250  249  242 | -/-
27f   mrs   E    |  244    0    0 | -/-
27f   mrs   A    |  234    1    0 | 90/0
27f   mrs   APK  |  249    0    0 | 90/0


## 27.0 preferred, earlier builds (27p: pn pf pL pM; 27p2: fin ref app tick mrp mrs p25; 27pk: AK; 27pa / 27pb: AP, APK, AK)
lane scenario cfg | magFrames stale>0.2% stale>2% | armed evals main/off
27p   pn    off  |  184  182  170 | -/-
27p   pn    E    |  184    0    0 | -/-
27p   pn    A    |  185    0    0 | 0/118
27p   pf    off  |   97   97   94 | -/-
27p   pf    E    |   99    0    0 | -/-
27p   pf    A    |   96    1    0 | 0/34
27p   pL    off  |  179  177  165 | -/-
27p   pL    E    |  179    0    0 | -/-
27p   pL    A    |  185    0    0 | 0/118
27p   pM    off  |   99   99   96 | -/-
27p   pM    E    |   97    0    0 | -/-
27p   pM    A    |   99    1    0 | 0/34
27p2  fin   off  |  189  189  183 | -/-
27p2  fin   E    |  189    0    0 | -/-
27p2  fin   A    |  186    3    3 | 57/69
27p2  ref   off  |  239  238  232 | -/-
27p2  ref   E    |  248    0    0 | -/-
27p2  ref   A    |  248    1    0 | 0/58
27p2  app   off  |  375  373  361 | -/-
27p2  app   E    |  358    0    0 | -/-
27p2  app   A    |  373  192  192 | 123/0
27p2  tick  off  |  366  364  352 | -/-
27p2  tick  E    |  363    0    0 | -/-
27p2  tick  A    |  370  242  240 | 130/0
27p2  mrp   off  |  151  150  143 | -/-
27p2  mrp   E    |  155    0    0 | -/-
27p2  mrp   A    |  147    0    0 | 0/87
27p2  mrs   off  |  236  235  229 | -/-
27p2  mrs   E    |  258    0    0 | -/-
27p2  mrs   A    |  253    1    0 | 1/81
27p2  p25   off  |  181  181  175 | -/-
27p2  p25   E    |  184    0    0 | -/-
27p2  p25   A    |  183    1    0 | 0/118
27p2  rest  off  |    0    0    0 | -/-
27p2  rest  E    |    0    0    0 | -/-
27p2  rest  A    |    0    0    0 | 0/0
27pk  tick  AK   |  367    0    0 | 130/0
27pk  app   AK   |  357  143  143 | 125/0
27pk  ref   AK   |  240    0    0 | 0/58
27pa  pn    AP   |  181    0    0 | 0/59
27pa  pf    AP   |   98    1    0 | 0/34
27pa  fin   AP   |  186    3    3 | 59/69
27pb  pf    AK   |   98    0    0 | 0/34
27pb  pf    APK  |   98    0    0 | 0/34
27pb  fin   AK   |  185    3    3 | 57/69
27pb  fin   APK  |  186    1    1 | 59/69
