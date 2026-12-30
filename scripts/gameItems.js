function alwaysTrue(){return true;}
function alwaysFalse(){return false;}
function doNothing(){}
function BaseGameItem(image,passable,onenter,takeable,ontake,eatable,oneat){
	this.image=image;
	this.passable=passable || alwaysFalse;
	this.onenter=onenter || doNothing;
	this.takeable=takeable || alwaysFalse;
	this.ontake=ontake || doNothing;
	this.eatable=eatable || alwaysFalse;
	this.oneat=oneat || doNothing;
}
var gameItems={
	"none":new BaseGameItem("empty",alwaysTrue,doNothing,alwaysFalse,doNothing,alwaysFalse,doNothing),
	"tent":{
		image:"tent",
		spawnCount:1,
		canSpawn:function(mapCell){
			return(mapCell.terrain=="tree" && mapCell.item=="none" && mapCell.creature=="none");
		},
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){	
			creature.player.counters.hunger+=Math.floor(creature.player.counters.awake/3);
			creature.player.counters.awake=0;
			if(creature.player.counters.sleepDeprivation>0){
				creature.player.counters.hunger+=8*60;
				creature.player.counters.sleepDeprivation--;
			}
			creature.player.game.pushController(new CampController(creature.player.game));
		},
		onSpawn:function(creature,mapCell){	}
	},
	//////////////////////////////////////////////////////////////
	"crimsonsign":{
		image:"crimsonsign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"coppersign":{
		image:"coppersign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"goldsign":{
		image:"goldsign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"jadesign":{
		image:"jadesign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"turquoisesign":{
		image:"turquoisesign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"azuresign":{
		image:"azuresign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"amethystsign":{
		image:"amethystsign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	"silversign":{
		image:"silversign",
		passable:alwaysFalse,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
		}
	},
	//////////////////////////////////////////////////////////////
	"crimsonhouse":{
		image:"crimsonhouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			if(mapCell.shop!=null){
				if(creature.player){
					creature.player.game.pushController(new ShopController(creature.player.game,mapCell.shop));
				}
			}
		}
	},
	"copperhouse":{
		image:"copperhouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	"goldhouse":{
		image:"goldhouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	"jadehouse":{
		image:"jadehouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	"turquoisehouse":{
		image:"turquoisehouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	"azurehouse":{
		image:"azurehouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	"amethysthouse":{
		image:"amethysthouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	"silverhouse":{
		image:"silverhouse",
		passable:alwaysTrue,
		takeable:alwaysFalse,
		eatable:alwaysFalse,
		onenter:function(creature,mapCell){
			gameItems.crimsonhouse.onenter(creature,mapCell);
		}
	},
	///////////////////////////////////////////////////////////////
	"crimsontown":{
		image:"crimsontown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			if(creature.player){
				creature.player.game.pushController(new CityController(creature.player.game,creature.player.game.atlas.columns[creature.player.atlasColumn].rows[creature.player.atlasRow].city));
			}
		}
	},
	"coppertown":{
		image:"coppertown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"goldtown":{
		image:"goldtown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"jadetown":{
		image:"jadetown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"turquoisetown":{
		image:"turquoisetown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"azuretown":{
		image:"azuretown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"amethysttown":{
		image:"amethysttown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"silvertown":{
		image:"silvertown",
		passable:function(creature,mapCell){
			return true;
		},
		takeable:function(creature,mapCell){
			return false;
		},
		eatable:function(creature,mapCell){ return false; },
		onenter:function(creature,mapCell){
			gameItems.crimsontown.onenter(creature);
		}
	},
	"crimsonberries":{
		image:"crimsonberries",
		foodName:"crimsonberries",
		foodValue:0,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"copperberries":{
		image:"copperberries",
		foodName:"copperberries",
		foodValue:1,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"goldberries":{
		image:"goldberries",
		foodName:"goldberries",
		foodValue:2,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"jadeberries":{
		image:"jadeberries",
		foodName:"jadeberries",
		foodValue:3,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"turquoiseberries":{
		image:"turquoiseberries",
		foodName:"turquoiseberries",
		foodValue:4,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"azureberries":{
		image:"azureberries",
		foodName:"azureberries",
		foodValue:5,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"amethystberries":{
		image:"amethystberries",
		foodName:"amethystberries",
		foodValue:6,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
	"silverberries":{
		image:"silverberries",
		foodName:"silverberries",
		foodValue:7,
		passable:function(creature,mapCell){
			return false;
		},
		takeable:function(creature,mapCell){
			return true;
		},
		eatable:function(creature,mapCell){ return true; },
		ontake:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)+1;
		},
		oneat:function(creature,mapCell){
			creature.player.foods[this.foodName]=(creature.player.foods[this.foodName]||0)-1;
			creature.player.counters.starvation=Math.max(0,creature.player.counters.starvation-this.foodValue);
		}
	},
};