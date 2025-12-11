== post fitment tests
- grub screws: tbd
  - 2.1463 is cool
- pot
  - +.25mm over dim | printed flat (slot is normal to printer layers)
  - +.1mm over dim  | printed with flat facing down
  - +.05mm over dim | printed with flat facing up

== post prototype test
- things worked really well, just need to make outer
- I want to keep the pivot point at 0,0,0
- design a handle with a button and through holes, maybe make it two parts that pin together?
  - get better at printing the thing for the rotation limiter, that was a pretty good idea though!
- how should it attach to the table?
- write verilog for the calibration code?
- pins are fine width, I can just drill them to 3/32, but they should be longer I think to make it easy
  - just wrap them all in zip ties on the day?

== post the last test which I thought would be the last test (heh)
- make the inner chassis part B actually have the boolean from inner cut right
  - boolean was disabled :/
- make the booleans for the circle recepticles have the square on top
  - done
- pan on just cutting part of the tip off the rod in the potentionmeter

== idea when doing the next revision
- we could maybe have the inner chassis pot run in sideways? that would help a lot with bottom clearance, and be nicer, this would just be a drop in change to inner_chassis_a, and maybe a hole through outer_chassis_a for the wires to run through? and if outer_chassis_a's pot can slot in sideways the long way, then all the wires can come out the same area
- to do:
  - make outer_chassis_a's pot insert from the long side of outer_chassis_a
  - make inner_chassis_a's pot insert from the side pointing twoards outer_chassis_a
  - make a hole through the inner chassis parts to run the switch wires through
- did all that

- todo machining wise:
  - remove .250 from the shaft of two potentionmeters

== 2025_11_30 -- notes
- everything on the test went great
- Just started two more copies of it, and that'll be everything done except wiring and the stick_upper
- todo:
  - need to mill two pots shafts down by .250, but that should be easy
  - be patient and drill out all pin holes before assembly, the ones inset by 2.5mm break out if you just force it
  - get switches and make the sticks
  - wiring for everything
  - need to do bread/protoboard for it? could also just solder wires together and e-tape over it
  - plan out how to do calibration verilog, we could do that in hardware?
