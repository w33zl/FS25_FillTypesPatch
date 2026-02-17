CustomMultiOptionDialog = {}
CustomMultiOptionDialog.ACTION = {}
CustomMultiOptionDialog.ACTION.OK = 2
CustomMultiOptionDialog.ACTION.SECONDARY = 4
CustomMultiOptionDialog.ACTION.BACK = 3
CustomMultiOptionDialog.ACTION.CANCEL = 1

local MultiOptionDialog_mt = Class(CustomMultiOptionDialog, MultiOptionDialog)
function CustomMultiOptionDialog.register()
	local instance = MultiOptionDialog.new()
	g_gui:loadGui("dataS/gui/dialogs/MultiOptionDialog.xml", "CustomMultiOptionDialog", instance)
	CustomMultiOptionDialog.INSTANCE = instance
	
end
function CustomMultiOptionDialog.showEx(callback, target, text, title, okButton, cancelButton, secondaryButton, backButton, dialogType, callbackArgs, disableOpenSound)
	if MultiOptionDialog.INSTANCE == nil then
		return nil
	end
	local instance = CustomMultiOptionDialog.INSTANCE
	-- profile
	instance:setCallback(callback, target, callbackArgs)
	instance:setDialogType(Utils.getNoNil(dialogType, DialogElement.TYPE_QUESTION))
	-- instance.buttonCancel.profile = "buttonActivate"
	-- instance.buttonActivate.profile = "buttonCancel"
	instance:setButtonTexts(cancelButton, okButton, backButton, secondaryButton)
	-- instance.buttonCancel:applyProfile("buttonActivate")
	-- instance.buttonActivate:applyProfile("buttonMenuSwitch")
	
	instance.buttonActivate.parent:invalidateLayout()
	instance:setTitle(title)
	instance:setText(text)
	instance:setDisableOpenSound(disableOpenSound)
	g_gui:showDialog("CustomMultiOptionDialog")
	return instance
end
function CustomMultiOptionDialog.show(callback, target, text, title, okButton, cancelButton, secondaryButton, backButton, dialogType, callbackArgs, disableOpenSound, okButtonProfile, secondaryButtonProfile)
	local response = CustomMultiOptionDialog.showEx(callback, target, text, title, okButton, cancelButton, secondaryButton, backButton, dialogType, callbackArgs, disableOpenSound)
	local instance = CustomMultiOptionDialog.INSTANCE
	if okButtonProfile ~= nil then
		instance.buttonCancel:applyProfile(okButtonProfile)
	end
	if secondaryButtonProfile ~= nil then
		instance.buttonActivate:applyProfile(secondaryButtonProfile)
	end
	
	return response
end

function CustomMultiOptionDialog:onBack(sender)
	return self:sendCallback(CustomMultiOptionDialog.ACTION.CANCEL)
end

function CustomMultiOptionDialog:onAccept(sender)
	return self:sendCallback(CustomMultiOptionDialog.ACTION.OK)
end

function CustomMultiOptionDialog:onCancel(sender)
	return self:sendCallback(CustomMultiOptionDialog.ACTION.BACK)
end

function CustomMultiOptionDialog:onActivate()
	return self:sendCallback(CustomMultiOptionDialog.ACTION.SECONDARY)
end

CustomMultiOptionDialog.register()