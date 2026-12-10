import sys
# SPIKE i15b C3: at the committed width and container (16+'s `layoutResting` rule) the box is fitted to the live HEIGHT
# (the content laid out at the committed R, as HeaderSlotLayout does), its WIDTH carries the measurement; during a
# resize's animated pass it is fitted to the slot width (C2: the fresh ideal height).
p = sys.argv[1]
s = open(p).read()

def rep(old, new):
    global s
    assert s.count(old) == 1, old[:80]
    s = s.replace(old, new)

rep("""            .frame(minWidth: 0, idealWidth: plan.boxIdealWidth, maxWidth: .infinity, minHeight: plan.boxFloor,
                   maxHeight: plan.boxLimit)
            .aspectRatio(plan.ratio, contentMode: .fit)""",
"""            .frame(minWidth: 0, idealWidth: plan.boxIdealWidth, maxWidth: .infinity, minHeight: plan.boxFloor,
                   maxHeight: plan.boxLimit, alignment: .topLeading)
            .aspectRatio(plan.ratio, contentMode: .fit)""")

rep("""                        let _ = Self.noteBox(g.size, plan: plan, reporter: reporter)
                        Color.clear
                    }
                }
            })
            .padding(.bottom, plan.outerPad)""",
"""                        let _ = Self.noteBox(g.size, plan: plan, reporter: reporter)
                        Color.clear
                    }
                }
            })
            // SPIKE i15b (C3): at the committed viewport the box takes its ideal ratio at the live height (no width
            // proposal), re-framed at the slot width; otherwise both are neutral.
            .fixedSize(horizontal: plan.boxFitsHeight, vertical: false)
            .frame(width: plan.boxFitsHeight ? plan.boxWidth : nil, height: plan.boxHeight, alignment: .topLeading)
            .padding(.bottom, plan.outerPad)""")

rep("""        let r = size.height / (1 - plan.boxProgress) + plan.boxMin""",
"""        // The child's ideal ratio is `(W / (1 − q)) : (R − m′)`, whichever side the box was fitted to.
        guard size.height >= 0, let ideal = plan.boxIdealWidth else { return false }
        let r = ideal * size.height / size.width + plan.boxMin""")

rep("""            reporter.measured(r, width: size.width)""",
"""            reporter.measured(r, width: plan.boxWidth ?? size.width)""")

rep("""    var boxProgress: CGFloat = 0
    var boxMin: CGFloat = 0""",
"""    var boxProgress: CGFloat = 0
    var boxMin: CGFloat = 0
    /// C3: fitted to the live height (`boxHeight`, the committed `R`'s), not to the slot width.
    var boxFitsHeight = false
    var boxHeight: CGFloat?""")

rep("""                boxProgress = q
                boxMin = mm
                return
            }""",
"""                boxProgress = q
                boxMin = mm
                // 16+'s rule (`HeaderMath.layoutResting`): at the committed width and container the layout keeps the
                // committed `R` (a header content change moves the header with the content's inset, in the state's
                // commit); a resize's animated pass follows the content's ideal height at the slot width.
                if abs(slot.width - m.width) <= 0.5, abs(container - live.committedContainer) <= 0.5 {
                    let lh = Swift.max(HeaderMath.liveHeight(width: slot.width, containerHeight: H, natural: live.natural,
                                                             live), Self.minimumHeight)
                    boxFitsHeight = true
                    boxHeight = Swift.max(lh - mm, Self.boxFloorHeight)
                }
                return
            }""")

open(p, 'w').write(s)
print("C3 applied")
