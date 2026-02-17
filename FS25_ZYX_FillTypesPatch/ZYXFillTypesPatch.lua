--[[
Fixes a base game bug causing issues if two mods change the same filltype but the latter ones do not define texture paths.

Author:     w33zl / Open Modding Alliance
Version:    1.0.0
Modified:   2026-02-17

Changelog:


_______________________________________________________________________________

EXAMPLE:

Mod A and Mob B both change the WHEAT filltype, however only Mod A actually defines a texture path.

MOD A XML:
    <fillType name="WHEAT">
        <textures diffuseColor="customWheat_diffuse.png" />
    </fillType>

MOD B XML:
    <fillType name="WHEAT">
        <textures unitSize="0.5"  />
    </fillType>

After MOD A is loaded, the path will look like this (all good so far):
    fillTypePath = "C:/ModsFolders/FS25_MOD_A/customWheat_diffuse.png"

After MOD B is loaded, the path will now look like this (causing errors):
    fillTypePath = "C:/ModsFolders/FS25_MOD_B/C:/ModsFolders/FS25_MOD_A/customWheat_diffuse.png"

This is because the base path of MOD A is prepended to the texture path of MOD B.
]]

local FillTypesPatch = Mod:init()

-- Just to ensure we never get a nil error no matter what happens
-- FillTypeDesc = FillTypeDesc or {}


---*** Copied from gameSource\scripts\fillTypes\FillTypeDesc.lua game version v1.15.0.0 ***---
--- Issue found by FirenzeIT in Seasonal Prices (#11). Root cause identified by w33zl and Farmstim Tim.
-- FillTypeDesc.loadFromXMLFile = Utils.overwrittenFunction(FillTypeDesc.loadFromXMLFile, function(self, superFunc, xmlFile, key, baseDirectory, customEnvironment, ...)
--     local isEmpty = true
--     local oldDiffuseMapFilename = nil
--     if self.layerTextures ~= nil then        
        
--         isEmpty = self.layerTextures.diffuseMapFilename == nil
--     end

--     if not isEmpty then
--         Log:var("self.layerTextures.diffuseMapFilename [BEFORE]", self.layerTextures.diffuseMapFilename)
--         oldDiffuseMapFilename = self.layerTextures.diffuseMapFilename
--     end

--     local retVal = superFunc(self, xmlFile, key, baseDirectory, customEnvironment, ...)
    
--     if self.layerTextures ~= nil and not isEmpty then
--         -- check if ":/" occurs anywhere else than in the first position of the string diffuseMapFilename
--         local isError = string.find(self.layerTextures.diffuseMapFilename, ":/", 3) ~= nil

--         -- local testValue = xmlFile:getValue(key .. ".textures#diffuse", self.layerTextures.diffuseMapFilename, baseDirectory)
--         -- local testValue2 = xmlFile:getValue(key .. ".textures#diffuse", self.layerTextures.diffuseMapFilename)
--         -- local testValue3 = xmlFile:getValue(key .. ".textures#diffuse")
--         -- Log:var("testValue", testValue)
--         -- Log:var("testValue2", testValue2)
--         -- Log:var("testValue3", testValue3)
        
--         -- Log:var("isEmpty", isEmpty)
--         Log:var("self.layerTextures.diffuseMapFilename [AFTER]", self.layerTextures.diffuseMapFilename)

--         Log:var("isError", isError)

--         if isError then
--             self.layerTextures.diffuseMapFilename = xmlFile:getValue(key .. ".textures#diffuse", oldDiffuseMapFilename)
--             -- self.layerTextures.diffuseMapFilename = xmlFile:getValue(key .. ".textures#diffuse", self.layerTextures.diffuseMapFilename or baseDirectory)

--             Log:var("self.layerTextures.diffuseMapFilename [FIXED]", self.layerTextures.diffuseMapFilename)
--         end


        
--     end
    
--     return retVal
-- end)

local ClassUtil = FillTypesPatch.__g.ClassUtil -- Prevent null issues (why Giants, why?...)


--- This function creates a safer wrapper around XML file path value retrieval solving a base game bug.
--- The bug occurs when two (or more) mods change/add a filltype with the same name, and at least one of the mods does not define texture paths (except the first mod can omit the path safely)
--- @param xmlFile table The XML file object to retrieve the value from
--- @param key string The key to retrieve the XML value from
--- @param defaultValue any The default value to return if the value is nil
--- @param baseDir string The mod base directory
--- @return string|nil "Either the XML value + the base directory, or the default value (which can be nil)"
local function safeGetPath(xmlFile, key, defaultValue, baseDir)
    return xmlFile:getValue(key, nil, baseDir) or defaultValue
end

FillTypeDesc.loadFromXMLFile = Utils.overwrittenFunction(FillTypeDesc.loadFromXMLFile, function(self, superFunc, xmlFile, key, baseDirectory, customEnvironment, ...)
    self.name = xmlFile:getValue(key.."#name")
    --// Log:var("ClassUtil.getIsValidIndexName", ClassUtil.getIsValidIndexName) -- Why is this ever nil, what is the purpose of that?!
    if not ClassUtil.getIsValidIndexName(self.name) then
        Logging.warning("'%s' is not a valid name for a fillType. Ignoring fillType!", self.name)
        return false
    else
        self.name = string.upper(self.name)
    end

    self.title = xmlFile:getValue(key.."#title", self.title, customEnvironment)
    self.achievementName = xmlFile:getValue(key.."#achievementName", self.achievementName)

    self.showOnPriceTable = xmlFile:getValue(key.."#showOnPriceTable", self.showOnPriceTable)
    self.unitShort =  xmlFile:getValue(key.."#unitShort", self.unitShort, customEnvironment)

    self.isBulkType =  xmlFile:getValue(key.."#isBulkType", false)
    self.isPalletType =  xmlFile:getValue(key.."#isPalletType", false)
    self.isBaleType =  xmlFile:getValue(key.."#isBaleType", false)

    self.massPerLiter = xmlFile:getValue(key..".physics#massPerLiter", self.massPerLiter * 1000) * 0.001
    self.maxPhysicalSurfaceAngle = Utils.getNoNilRad(xmlFile:getValue(key..".physics#maxPhysicalSurfaceAngle"), self.maxPhysicalSurfaceAngle)

    --HACK: Temporary fix to work around base game bug
    self.hudOverlayFilename = safeGetPath(xmlFile, key..".image#hud", self.hudOverlayFilename, baseDirectory)
    self.palletFilename = safeGetPath(xmlFile, key..".pallet#filename", self.palletFilename, baseDirectory)
    -- self.hudOverlayFilename = xmlFile:getValue(key..".image#hud", self.hudOverlayFilename, baseDirectory)
    -- self.palletFilename = xmlFile:getValue(key..".pallet#filename", self.palletFilename or baseDirectory)

    self.pricePerLiter = xmlFile:getValue(key..".economy#pricePerLiter", self.pricePerLiter)

    local economicCurve = {}
    xmlFile:iterate(key .. ".economy.factors.factor", function(_, factorKey)
        local period = xmlFile:getValue(factorKey .. "#period")
        local factor = xmlFile:getValue(factorKey .. "#value")

        if period ~= nil and factor ~= nil then
            economicCurve[period] = factor
        end
    end)

    for period=SeasonPeriod.EARLY_SPRING, SeasonPeriod.LATE_WINTER do
        self.economy.factors[period] = economicCurve[period] or self.economy.factors[period] or 1
        self.economy.history[period] = self.economy.factors[period] * self.pricePerLiter
    end

    -- Log:var("self.layerTextures.diffuseMapFilename [BEFORE]", self.layerTextures.diffuseMapFilename)
    -- self.layerTextures.diffuseMapFilename = xmlFile:getValue(key .. ".textures#diffuse", self.layerTextures.diffuseMapFilename or baseDirectory)
    -- Log:var("self.layerTextures.diffuseMapFilename [AFTER]", self.layerTextures.diffuseMapFilename)

    --HACK: Temporary fix to work around base game bug
    self.layerTextures.diffuseMapFilename = safeGetPath(xmlFile, key .. ".textures#diffuse", self.layerTextures.diffuseMapFilename, baseDirectory)
    self.layerTextures.normalMapFilename = safeGetPath(xmlFile, key .. ".textures#normal", self.layerTextures.normalMapFilename, baseDirectory)
    self.layerTextures.heightMapFilename = safeGetPath(xmlFile, key .. ".textures#height", self.layerTextures.heightMapFilename, baseDirectory)
    self.layerTextures.displacementMapFilename = safeGetPath(xmlFile, key .. ".textures#displacement", self.layerTextures.displacementMapFilename, baseDirectory)
    self.layerTextures.distanceFilename = safeGetPath(xmlFile, key .. ".textures#distance", self.layerTextures.distanceFilename, baseDirectory)
    -- self.layerTextures.diffuseMapFilename = xmlFile:getValue(key .. ".textures#diffuse", self.layerTextures.diffuseMapFilename, baseDirectory)
    -- self.layerTextures.normalMapFilename = xmlFile:getValue(key .. ".textures#normal", self.layerTextures.normalMapFilename, baseDirectory)
    -- self.layerTextures.heightMapFilename = xmlFile:getValue(key .. ".textures#height", self.layerTextures.heightMapFilename, baseDirectory)
    -- self.layerTextures.displacementMapFilename = xmlFile:getValue(key .. ".textures#displacement", self.layerTextures.displacementMapFilename, baseDirectory)
    -- self.layerTextures.distanceFilename = xmlFile:getValue(key .. ".textures#distance", self.layerTextures.distanceFilename, baseDirectory)

    

    self.layerTextures.isValid = self.layerTextures.diffuseMapFilename ~= nil and self.layerTextures.normalMapFilename ~= nil and self.layerTextures.heightMapFilename ~= nil and self.layerTextures.displacementMapFilename ~= nil

    self.layerParameters.unitSize = xmlFile:getValue(key .. ".textures#unitSize", self.layerParameters.unitSize)
    self.layerParameters.displacementMaxHeight = xmlFile:getValue(key .. ".textures#displacementMaxHeight", self.layerParameters.displacementMaxHeight)
    self.layerParameters.blendContrast = xmlFile:getValue(key .. ".textures#blendContrast", self.layerParameters.blendContrast)
    self.layerParameters.noiseScale = xmlFile:getValue(key .. ".textures#noiseScale", self.layerParameters.noiseScale)
    self.layerParameters.fillBlendStart = xmlFile:getValue(key .. ".textures#fillBlendStart", self.layerParameters.fillBlendStart)
    self.layerParameters.porosityAtZeroRoughness = xmlFile:getValue(key .. ".textures#porosityAtZeroRoughness", self.layerParameters.porosityAtZeroRoughness)
    self.layerParameters.porosityAtFullRoughness = xmlFile:getValue(key .. ".textures#porosityAtFullRoughness", self.layerParameters.porosityAtFullRoughness)
    self.layerParameters.firmness = xmlFile:getValue(key .. ".textures#firmness", self.layerParameters.firmness)
    self.layerParameters.viscosity = xmlFile:getValue(key .. ".textures#viscosity", self.layerParameters.viscosity)
    self.layerParameters.firmnessWet = xmlFile:getValue(key .. ".textures#firmnessWet", self.layerParameters.firmness) -- use the firmness as the default

    self.prioritizedEffectType = xmlFile:getValue(key..".effects#prioritizedEffectType", self.prioritizedEffectType)
    self.fillSmokeColor = xmlFile:getValue(key..".effects#fillSmokeColor", self.fillSmokeColor, true)
    self.fruitSmokeColor = xmlFile:getValue(key..".effects#fruitSmokeColor", self.fruitSmokeColor, true)

    for _, particleKey in xmlFile:iterator(key .. ".effects.particle") do
        local particle = {}
        particle.particleType = xmlFile:getValue(particleKey .. "#particleType")
        if particle.particleType ~= nil then
            particle.filename = xmlFile:getValue(particleKey .. "#filename", nil, baseDirectory)
            if particle.filename ~= nil then
                particle.useFillTexture = xmlFile:getValue(particleKey .. "#useFillTexture", false)
                particle.emitCountScale = xmlFile:getValue(particleKey .. "#emitCountScale", 1)
                particle.spriteScaleX = xmlFile:getValue(particleKey .. "#spriteScaleX")
                particle.spriteScaleY = xmlFile:getValue(particleKey .. "#spriteScaleY")

                self.particles[particle.particleType] = particle
            else
                Logging.xmlWarning(xmlFile, "Missing filename in '%s'", particleKey)
            end

        else
            Logging.xmlWarning(xmlFile, "Missing particleType in '%s'", particleKey)
        end
    end

    self.alphaClip = {}
    self.alphaClip.value = xmlFile:getValue(key .. ".effects.alphaClip#value", self.alphaClip.value)
    self.alphaClip.sharpness = xmlFile:getValue(key .. ".effects.alphaClip#sharpness", self.alphaClip.sharpness)
    self.alphaClip.gradientScale = xmlFile:getValue(key .. ".effects.alphaClip#gradientScale", self.alphaClip.gradientScale)
    self.alphaClip.alphaScale = xmlFile:getValue(key .. ".effects.alphaClip#alphaScale", self.alphaClip.alphaScale)
    self.alphaClip.beltAlphaScale = xmlFile:getValue(key .. ".effects.alphaClip#beltAlphaScale", self.alphaClip.beltAlphaScale)

--#debug    -- store the path to the xml file, so we can reload the data (debugging only)
--#debug    if self.xmlFilename == nil then
--#debug        self.xmlFilename = xmlFile.filename
--#debug        self.xmlKey = key
--#debug        self.xmlBaseDirectory = baseDirectory
--#debug        self.xmlCustomEnvironment = customEnvironment
--#debug    end

    return true
end)