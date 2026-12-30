var gameTerrains={
	"none":{
		image:"empty",
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
		}
	},
	"blank":{
		image:"blank",
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
		}
	},
	"command":{
		image:"blank",
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
			creature.player.game.controllers[0].handleCommand(mapCell.command);
		}
	},
	"invisiblewall":{
		image:"blank",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"grass":{
		image:"grass",
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
			if(creature.player!=null){
				creature.player.game.incrementTimers(2);
			}
		}
	},
	"path":{
		image:"path",
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
			if(creature.player!=null){
				creature.player.game.incrementTimers(1);
			}
		}
	},
	"tree":{
		image:"tree",
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
			if(creature.player!=null){
				creature.player.game.incrementTimers(5);
			}
		}
	},
	"treewall":{
		image:"tree",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"water":{
		image:"water",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature){
		}
	},
	"crimsonbrick":{
		image:"crimsonbrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"copperbrick":{
		image:"copperbrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"goldbrick":{
		image:"goldbrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"jadebrick":{
		image:"jadebrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"turquoisebrick":{
		image:"turquoisebrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"azurebrick":{
		image:"azurebrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"amethystbrick":{
		image:"amethystbrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"silverbrick":{
		image:"silverbrick",
		passable:function(creature,mapCell){
			return false;
		},
		onenter:function(creature,mapCell){
		}
	},
	"bush":{
		image:"bush",
		spawnCount:20,
		respawnInterval:24*60,
		berryGenerator:{
			"none":256,
			"crimsonberries":128,
			"copperberries":64,
			"goldberries":32,
			"jadeberries":16,
			"turquoiseberries":8,
			"azureberries":4,
			"amethystberries":2,
			"silverberries":1
		},
		passable:function(creature,mapCell){
			return true;
		},
		onenter:function(creature,mapCell){
			mapCell.respawn=creature.player.counters.game+this.respawnInterval;
			creature.player.game.incrementTimers(5);
		},
		canSpawn:function(mapCell){
			return mapCell.terrain=="tree" && mapCell.item=="none" && mapCell.creature=="none";
		},
		onSpawn:function(mapCell){
			mapCell.respawn=0;
		},
		onupdate:function(game,mapCell){
			if(mapCell.item=="none" && game.player.counters.game>=mapCell.respawn){
				mapCell.item = Utility.randomGenerator(this.berryGenerator);
				mapCell.respawn=game.player.counters.game+this.respawnInterval;
			}
		}
	}
};