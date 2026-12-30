function CityController(game,city){
	this.game=game;
	this.city=city;
	this.mapRenderer = this.game.mapRenderer;
	this.showPlayer=function(){
		this.city.map.columns[this.city.playerX].rows[this.city.playerY].creature="tagon";
	};
	this.hidePlayer=function(){
		this.city.map.columns[this.city.playerX].rows[this.city.playerY].creature="none";
	};
	this.draw=function(){
		this.showPlayer();
		this.mapRenderer.render(this.city.map);
		this.hidePlayer();
	};
	this.updatePlayerStats=function(){
		this.game.updatePlayerStats();
	};
	this.movePlayer=function(deltaX,deltaY){
		var nextX=this.city.playerX+deltaX;
		var nextY=this.city.playerY+deltaY;
		if(nextX<0 || nextY<0 || nextX>=this.city.map.width() || nextY>=this.city.map.height()){
			this.game.popController();
			return;
		}else{
			var terrainName = this.city.map.columns[nextX].rows[nextY].terrain;
			var terrain = gameTerrains[terrainName];
			if(terrain.passable(gameCreatures.tagon,this.city.map.columns[nextX].rows[nextY])){
				var itemName=this.city.map.columns[nextX].rows[nextY].item;
				var item = gameItems[itemName];
				if(item.passable(gameCreatures.tagon,this.city.map.columns[nextX].rows[nextY])){
					terrain.onenter(gameCreatures.tagon,this.city.map.columns[nextX].rows[nextY]);
					item.onenter(gameCreatures.tagon,this.city.map.columns[nextX].rows[nextY]);
					this.city.playerX=nextX;
					this.city.playerY=nextY;
				}
			}
		}
	};
}