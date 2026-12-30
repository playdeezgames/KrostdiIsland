function CampController(game){
	this.game=game;
	this.map = new Map(this.game.mapOptions.columns,this.game.mapOptions.rows,{terrain:"grass",item:"none",creature:"none",effect:"none"});
	this.mapRenderer = this.game.mapRenderer;
	for(var column=0;column<this.map.width();++column){
		this.map.columns[column].rows[0].terrain="treewall";
		this.map.columns[column].rows[this.map.height()-1].terrain="treewall";
	}
	for(var row=0;row<this.map.width();++row){
		this.map.columns[0].rows[row].terrain="treewall";
		this.map.columns[this.map.height()-1].rows[row].terrain="treewall";
	}
	this.map.columns[this.game.mapOptions.centerX].rows[this.game.mapOptions.centerY].item="tent";
	this.map.columns[2].rows[this.map.height()-1].terrain="grass";
	this.playerX=this.game.mapOptions.centerX;
	this.playerY=this.game.mapOptions.centerY;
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
		if(nextX<0 || nextY<0 || nextX>=this.map.width() || nextY>=this.map.height()){
			this.game.popController();
			return;
		}else{
			var terrainName = this.map.columns[nextX].rows[nextY].terrain;
			var terrain = gameTerrains[terrainName];
			if(terrain.passable(gameCreatures.tagon,this.map.columns[this.playerX].rows[this.playerY])){
				this.playerX=nextX;
				this.playerY=nextY;
			}
		}
	};
}