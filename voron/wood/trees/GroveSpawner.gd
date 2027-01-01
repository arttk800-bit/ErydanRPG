extends RefCounted

# Ordered by the existing chop bits, not by enum value. Keep old slots stable.
const SPECIES=[
 preload("res://wood/trees/scenes/Fir.tscn"),
 preload("res://wood/trees/scenes/Pine.tscn"),
 preload("res://wood/trees/scenes/Birch.tscn"),
 preload("res://wood/trees/scenes/Oak.tscn"),
 preload("res://wood/trees/scenes/AutumnBeech.tscn"),
 preload("res://wood/trees/scenes/DeadTree.tscn"),
 preload("res://wood/trees/scenes/SwampWillow.tscn")
]
const SEED=6107

static func plant(parent:Node3D,slot:int,ground:Vector3):
 var rng=RandomNumberGenerator.new()
 rng.seed=SEED+slot*104729
 var tree=SPECIES[slot].instantiate()
 tree.tree_seed=rng.randi()
 tree.position=ground
 tree.rotation.y=rng.randf_range(-PI,PI)
 tree.scale=Vector3.ONE*.01*rng.randf_range(.91,1.08)
 parent.add_child(tree)
 return tree
