--!strict
-- Create(className, properties?, children?)
-- Properties are applied first and Parent last, so nothing replicates or lays
-- out half-configured.

return function(className: string, properties: { [string]: any }?, children: { Instance }?): any
	local instance: any = Instance.new(className)
	local parent: Instance? = nil

	if properties then
		for key, value in properties do
			if key == "Parent" then
				parent = value
			else
				instance[key] = value
			end
		end
	end

	if children then
		for _, child in children do
			child.Parent = instance
		end
	end

	instance.Parent = parent
	return instance
end
