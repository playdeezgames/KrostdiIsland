function EatController(game){
	this.game=game;
	var columns = this.game.mapOptions.columns;
	var rows = this.game.mapOptions.rows;
	this.map = new Map(columns,rows,{terrain:"blank",item:"none",creature:"none",effect:"none"});
	this.mapRenderer = this.game.mapRenderer;
	for(var column=0;column<columns;++column){
		this.map.columns[column].rows[0].terrain="crimsonbrick";
		this.map.columns[column].rows[rows-1].terrain="crimsonbrick";
	}
	for(var row=0;row<rows;++row){
		this.map.columns[0].rows[row].terrain="crimsonbrick";
		this.map.columns[columns-1].rows[row].terrain="crimsonbrick";
	}
	this.map.writeCharacters(1,1,"Time to eat");
	this.map.writeCharacters(1,rows-2,"Nothing");
	this.map.columns[0].rows[rows-2].terrain="blank";
	this.map.columns[0].rows[rows-2].character="normalcopperleft";
	var index=0;
	for(var i in this.game.player.foods){
		if(this.game.player.foods[i]>0){
			var column=(Math.floor(index/6))*2+2;
			var row = (index%6)*2+2;
			this.map.columns[column].rows[row].item=i;
			++index;
		}
	}
	this.playerX=columns-2;
	this.playerY=1;
	this.showPlayer=function(){
		this.map.columns[this.playerX].rows[this.playerY].creature="tagon";
	};
	this.hidePlayer=function(){
		this.map.columns[this.playerX].rows[this.playerY].creature="none";
	};
	this.draw=function(){
		this.showPlayer();
		this.mapRenderer.render(this.map);
		this.hidePlayer();
	};
	this.updatePlayerStats=function(){
		this.game.updatePlayerStats();
	};
	this.movePlayer=function(deltaX,deltaY){
		var nextX=this.playerX+deltaX;
		var nextY=this.playerY+deltaY;
		if(nextX<0||nextY<0||nextX>=columns||nextY>=rows){
			this.game.player.counters.hunger-=8*60;
			this.game.player.counters.starvation++;
			this.game.popController();
		}else{
			var cell = this.map.columns[nextX].rows[nextY];
			var terrain = gameTerrains[cell.terrain];
			var item = gameItems[cell.item];
			if(terrain.passable(gameCreatures["tagon"],cell)){
				this.playerX=nextX;
				this.playerY=nextY;
				if(item.eatable(gameCreatures["tagon"],cell)){
					item.oneat(gameCreatures["tagon"],cell);
					this.game.player.counters.hunger-=8*60;
					this.game.popController();
				}
			}else{
			}
		}
	};
}