local codes = {}


--[[Structure

codes["CODE NAME"] = {
	reward = {"Number Type"} ---> Number is how much of the Type you get. You can also give a tool as a value in the array.
	
	--Optional values:
	maxRedeems = Integer ---> The amount of times the code can be redeemed before it becomes invalid
	repeatable = Boolean ---> Whether a player can use the code more than once
	expiresAt  = Number  ---> When the code will expire. You can get this time by entering this into the command bar:   
                           --            print(os.time({year=2022, month=12, day=25, hour=0, minute = 0, second = 0}))
}

]]--

codes["RELEASE!"] = {
	reward = {"5000 Yen", "50 Spins", "25 LuckySpins"};
}

codes["RORB4GTA6"] = {
	reward = {"20 Spins", "25 LuckySpins"};
}

codes["GHPDAGOAT"] = {
	reward = {"1000 Yen", "10 Spins", "10 LuckySpins"};
}

codes["ZIROISZERO"] = {
	reward = {"500 Yen"};
}

codes["UZIISL"] = {
	reward = {"67 Yen"};
}

codes["MANIDADDY"] = {
	reward = {"10 Spins"};
}

codes["JSDEVSMAP"] = {
	reward = {"10 LuckySpins"};
}

codes["KBGBBG"] = {
	reward = {"5 Spins", "5 LuckySpins", "5 Yen"};
}

codes["3YEARS"] = {
	reward = {"3 LuckySpins", "3 Yen", "3 Spins"};
}

codes["REVENGERS"] = {
	reward = {"2000 Yen", "10 Spins", "10 LuckySpins"};
}
return codes