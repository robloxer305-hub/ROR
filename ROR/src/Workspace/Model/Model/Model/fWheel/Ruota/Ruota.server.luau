wait(0.3)
script.Parent.CustomPhysicalProperties = PhysicalProperties.new(
	0.3,
	0.9,
	script.Parent.CustomPhysicalProperties.Elasticity,
	script.Parent.CustomPhysicalProperties.FrictionWeight,
	script.Parent.CustomPhysicalProperties.ElasticityWeight
)