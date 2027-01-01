## The inner port keeps its original coordinates and the first twelve save
## slots. Negative chainage is the outer port, before the old kilometre post.
extends RefCounted
const START:=-405.
const DEPOT:=-16.
const BRIDGE:=173.
const FINISH:=353.
const JAMMER:=5
const HP:=[2.,4.,3.,3.,6.]
# Truck, emplacement, jammer, patrol boat, tracked gun. Each entry is
# [model, chainage on the road, offset from road centre at that point].
const POSTS:=[
	[0,37.,-21.],[1,69.,21.],[0,98.,-20.],
	[0,118.,20.],[1,144.,-23.],[2,204.,20.],
	[0,220.,-19.],[0,242.,19.],[1,261.,-23.],
	[0,282.,19.],[0,302.,-20.],[1,323.,22.],
	[0,-368.,17.],[1,-345.,-19.],[0,-326.,18.],[4,-307.,-19.],
	[3,-284.,30.],[3,-259.,-31.],[3,-240.,36.],[3,-217.,-28.],
	[3,-195.,33.],[3,-180.,-39.],[3,-159.,31.],[3,-137.,-29.],
	[0,-100.,19.],[1,-78.,-20.],[4,-57.,19.],[0,-36.,-18.],
	[0,8.,19.],[4,55.,-18.],[3,136.,-35.],[1,168.,19.],
	[4,227.,20.],[0,265.,19.],[4,302.,20.],[0,337.,-19.]]
