var gameCreatures={
	"none":{
		image:"empty",
		isPlayer:false
	},
	"tagon":{
		image:"tagon",
		isPlayer:true,
		eatInterval:8*60,
		onupdate:function(game,mapCell){
			var player=game.player;
			if(player!=null){
				if(player.counters.hunger>=this.eatInterval){
					game.pushController(new EatController(game));
				}
			}
		}
	}
};