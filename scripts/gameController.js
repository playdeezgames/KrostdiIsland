function BerryShop(){
	return {
		effect:"berryshop",
		generate:function(color){
			var result= {
				title:"Berry Shop",
				inventoryType:"foods",
				color:color,
				items:[{
					item:"crimsonberries",
					price: 1,
					supply:100,
					demand:100,
					pawnMultiplier:0.5
				},
				{
					item:"copperberries",
					price: 2,
					supply:50,
					demand:50,
					pawnMultiplier:0.5
				},				
				{
					item:"goldberries",
					price: 3,
					supply:25,
					demand:25,
					pawnMultiplier:0.5
				},				
				{
					item:"jadeberries",
					price: 5,
					supply:12,
					demand:12,
					pawnMultiplier:0.5
				},				
				{
					item:"turquoiseberries",
					price: 8,
					supply:6,
					demand:6,
					pawnMultiplier:0.5
				},				
				{
					item:"azureberries",
					price: 13,
					supply:3,
					demand:3,
					pawnMultiplier:0.5
				},				
				{
					item:"amethystberries",
					price: 21,
					supply:2,
					demand:2,
					pawnMultiplier:0.5
				},				
				{
					item:"silverberries",
					price: 34,
					supply:1,
					demand:1,
					pawnMultiplier:0.5
				}]
			};
			return result;
		}
	};
}

var gameController = {
	controllers:[],
	mapOptions:{
		x:0,
		y:0,
		centerX:7,
		centerY:7,
		columns:15,
		rows:15,
		cellWidth:32,
		cellHeight:32,
		mazeColumnStride:5,
		mazeRowStride:5,
		defaults:{terrain:"water",item:"none",creature:"none",effect:"none"}
	},
	statsMapOptions:{
		x:480,
		y:0,
		columns:5,
		rows:15,
		cellWidth:32,
		cellHeight:32,
		defaults:{terrain:"none",item:"none",creature:"none",effect:"none",character:"normalcrimson "}
	},
	mazeOptions:{
		columns:4,
		rows:4
	},
	atlasOptions:{
		columns:16,
		rows:16
	},
	pushController:function(controller){
		this.controllers.unshift(controller);
	},
	popController:function(){
		this.controllers.shift();
	},
	init:function(){
		this.controllers=[];
		this.pushController(this);
		this.context = document.getElementById("myCanvas").getContext('2d');
		this.imageManager = new ImageManager(this.context,gameImages,function(){ gameController.initGame(); });
	},
	incrementTimers:function(increase){
		this.player.counters.awake+=increase;
		if(this.player.counters.awake>=24*60){
			this.player.counters.awake-=24*60;
			this.player.counters.sleepDeprivation++;
		}
		this.player.counters.hunger+=increase;
		this.player.counters.game+=increase;
	},
	initGame:function(){
		this.mapRenderer = new MapRenderer(this.context,this.mapOptions,this.imageManager.images,gameTerrains,gameItems,gameCreatures,gameEffects);
		this.mapUpdater = new MapUpdater(this,gameTerrains,gameItems,gameCreatures,gameEffects);
		this.statsMapRenderer = new MapRenderer(this.context,this.statsMapOptions,this.imageManager.images,gameTerrains,gameItems,gameCreatures,gameEffects);
		this.statsMap = new Map(this.statsMapOptions.columns,this.statsMapOptions.rows,this.statsMapOptions.defaults);
		
		var directions = new Directions();
		var maze=new Maze(this.mazeOptions.columns,this.mazeOptions.rows,directions);
		var mazeGenerator = new MazeGenerator(directions);
		mazeGenerator.generate(maze);
		var flags=maze.flagify();
		flags = mazeGenerator.quadrupleFlags(flags);
		
		this.atlas=new Atlas(this.atlasOptions.columns,this.atlasOptions.rows,this.mapOptions.columns,this.mapOptions.rows,this.mapOptions.defaults);
		for(var atlasColumn=0;atlasColumn<this.atlasOptions.columns;++atlasColumn){
			for(var atlasRow=0;atlasRow<this.atlasOptions.rows;++atlasRow){
				var value=flags[atlasColumn][atlasRow];
				if(value==15){
					if(flags[atlasColumn+1][atlasRow-1]==0){
						value="15NE";
					}else if(flags[atlasColumn+1][atlasRow+1]==0){
						value="15SE";
					}else if(flags[atlasColumn-1][atlasRow+1]==0){
						value="15SW";
					}else if(flags[atlasColumn-1][atlasRow-1]==0){
						value="15NW";
					}
				}
				var table=mazeToMapTable[value];
				for(var mapColumn=0;mapColumn<this.mapOptions.columns;++mapColumn){
					for(var mapRow=0;mapRow<this.mapOptions.rows;++mapRow){
						var tableColumn=Math.floor(mapColumn/this.mapOptions.mazeColumnStride);
						var tableRow=Math.floor(mapRow/this.mapOptions.mazeRowStride);
						this.atlas.columns[atlasColumn].rows[atlasRow].columns[mapColumn].rows[mapRow].terrain=table[tableColumn][tableRow];
					}
				}
			}
		}
		
		maze=new Maze(flags.length,flags[0].length,directions);
		maze.deflagify(flags);
		maze.purgeZeros();
		maze.resetDoors();
		mazeGenerator.generate(maze);
		flags = maze.flagify();
		var towns=["crimson","copper","gold","jade","turquoise","azure","amethyst","silver"];
		var cities = Utility.duplicateArray(cityNames);
		var shops=[new BerryShop()];
		this.atlas.cities=[];
		var deadEnds=0;
		var cityBuilder = new CityBuilder();
		for(var atlasColumn=0;atlasColumn<this.atlasOptions.columns;++atlasColumn){
			for(var atlasRow=0;atlasRow<this.atlasOptions.rows;++atlasRow){
				var map = this.atlas.columns[atlasColumn].rows[atlasRow];
				var mazeCell = maze.columns[atlasColumn].rows[atlasRow];
				if(flags[atlasColumn][atlasRow]!=0){
					if(mazeCell.doors[0]!=null && mazeCell.doors[0].open){
						var column=this.mapOptions.centerX;
						for(var row=0;row<=this.mapOptions.centerY;++row){
							map.columns[column].rows[row].terrain="path";
						}
					}
					if(mazeCell.doors[1]!=null && mazeCell.doors[1].open){
						var row=this.mapOptions.centerY;
						for(var column=this.mapOptions.centerX;column<this.mapOptions.columns;++column){
							map.columns[column].rows[row].terrain="path";
						}
					}
					if(mazeCell.doors[2]!=null && mazeCell.doors[2].open){
						var column=this.mapOptions.centerX;
						for(var row=this.mapOptions.centerY;row<this.mapOptions.rows;++row){
							map.columns[column].rows[row].terrain="path";
						}
					}
					if(mazeCell.doors[3]!=null && mazeCell.doors[3].open){
						var row=this.mapOptions.centerY;
						for(var column=0;column<=this.mapOptions.centerX;++column){
							map.columns[column].rows[row].terrain="path";
						}
					}
					if(flags[atlasColumn][atlasRow]==1 || flags[atlasColumn][atlasRow]==2 || flags[atlasColumn][atlasRow]==4 || flags[atlasColumn][atlasRow]==8){
						deadEnds++
						var color = towns[0];
						map.columns[this.mapOptions.centerX].rows[this.mapOptions.centerY].item=color+"town";
						towns.push(towns.shift());
						var index=Utility.randomRange(0,cities.length-1);
						map.city = cityBuilder.buildCity(cities[index],color,flags[atlasColumn][atlasRow],this.mapOptions,shops[0]);
						shops.push(shops.shift());
						this.atlas.cities.push({
							name:cities[index],
							atlasColumn:atlasColumn,
							atlasRow:atlasRow
						});
						cities[index]=cities[cities.length-1];
						cities.pop();
					}
				}
			}
		}
		
		this.player={
			alive:true,
			atlasColumn:0,
			atlasRow:0,
			mapColumn:0,
			mapRow:0,
			money:0,
			counters:{awake:0,hunger:0,game:0,starvation:0,sleepDeprivation:0},
			foods:{},
			health:function(){
				return 10-this.counters.starvation-this.counters.sleepDeprivation;
			},
			game:this};
		
		gameCreatures["tagon"].player=this.player;
		var done=false;
		do{
			this.player.atlasColumn=Utility.randomRange(0,this.atlasOptions.columns-1);
			this.player.atlasRow=Utility.randomRange(0,this.atlasOptions.rows-1);
			this.player.mapColumn=Utility.randomRange(0,this.mapOptions.columns-1);
			this.player.mapRow=Utility.randomRange(0,this.mapOptions.rows-1);
			var cell = this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow].columns[this.player.mapColumn].rows[this.player.mapRow];
			var terrain = cell.terrain;
			done=gameTerrains[terrain].passable(gameCreatures["tagon"],cell);
		}while(!done);
		
		
		//spawn terrains
		for(var name in gameTerrains){
			var terrain = gameTerrains[name];
			var spawnCount= terrain.spawnCount || 0;
			while(spawnCount>0){
				var atlasColumn=Utility.randomRange(0,this.atlasOptions.columns-1);
				var atlasRow=Utility.randomRange(0,this.atlasOptions.rows-1);
				var mapColumn=Utility.randomRange(0,this.mapOptions.columns-1);
				var mapRow=Utility.randomRange(0,this.mapOptions.rows-1);
				var mapCell = this.atlas.columns[atlasColumn].rows[atlasRow].columns[mapColumn].rows[mapRow];
				if(terrain.canSpawn(mapCell)){
					mapCell.terrain=name;
					terrain.onSpawn(mapCell);
					spawnCount--;
				}
			}
		}
		
		//spawn terrains
		for(var name in gameItems){
			var item = gameItems[name];
			var spawnCount= item.spawnCount || 0;
			while(spawnCount>0){
				var atlasColumn=Utility.randomRange(0,this.atlasOptions.columns-1);
				var atlasRow=Utility.randomRange(0,this.atlasOptions.rows-1);
				var mapColumn=Utility.randomRange(0,this.mapOptions.columns-1);
				var mapRow=Utility.randomRange(0,this.mapOptions.rows-1);
				var mapCell = this.atlas.columns[atlasColumn].rows[atlasRow].columns[mapColumn].rows[mapRow];
				if(item.canSpawn(mapCell)){
					mapCell.item=name;
					item.onSpawn(mapCell);
					spawnCount--;
				}
			}
		}
		
		var map=this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow];
		map.writeCharacters(3,6," Welcome ","silver","inverted");
		map.writeCharacters(3,7,"   To    ","silver","inverted");
		map.writeCharacters(3,8," Krostdi ","silver","inverted");
		map.writeCharacters(3,9," Island! ","silver","inverted");
		
		this.showPlayer();
		this.updatePlayerStats();
		this.draw();
	},
	showPlayer:function(){
		this.map=this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow];
		this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow].columns[this.player.mapColumn].rows[this.player.mapRow].creature="tagon";
	},
	hidePlayer:function(){
		this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow].clearCharacters();
		this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow].columns[this.player.mapColumn].rows[this.player.mapRow].creature="none";
	},
	draw:function(){
		this.mapRenderer.render(this.map);
	},
	updatePlayerStats:function(){
		this.statsMap.writeCharacters(0,0,Utility.counterToHHMM(this.player.counters.awake),"azure");
		this.statsMap.writeCharacters(0,1,Utility.counterToHHMM(this.player.counters.hunger),"copper");
		
		var hearts=[];
		var health = this.player.health();
		if(health<0){
			this.player.alive=false;
			this.statsMap.writeCharacters(0,2,"DEAD!","crimson","inverted");
		}else{
			while(health>0){
				if(health>1){
					hearts.push("normalcrimsonfullheart");
					health-=2;
				}else{
					hearts.push("normalcrimsonhalfheart");
					health-=2;
				}
			}
			while(hearts.length<5){
				hearts.push("normalcrimsonemptyheart");
			}
			for(var index=0;index<5;++index){
				this.statsMap.columns[index].rows[2].character=hearts[index];
			}
		}
		var cash="$"+Math.min(this.player.money,9999);
		while(cash.length<5){cash=" "+cash;}
		this.statsMap.writeCharacters(0,3,cash,"gold");
		
		this.statsMapRenderer.render(this.statsMap);
	},
	movePlayer:function(deltaX,deltaY){
		if(!this.player.alive){
			return;
		}
		this.hidePlayer();
		var nextAtlasColumn = this.player.atlasColumn;
		var nextAtlasRow = this.player.atlasRow;
		var nextMapColumn = this.player.mapColumn+deltaX;
		var nextMapRow = this.player.mapRow+deltaY;

		var mapChanged=false;
		if(nextMapColumn<0){
			nextMapColumn+=this.mapOptions.columns;
			nextAtlasColumn--;
			mapChanged=true;
		}else if(nextMapColumn>=this.mapOptions.columns){
			nextMapColumn-=this.mapOptions.columns;
			nextAtlasColumn++;
			mapChanged=true;
		}
		if(nextMapRow<0){
			nextMapRow+=this.mapOptions.rows;
			nextAtlasRow--;
			mapChanged=true;
		}else if(nextMapRow>=this.mapOptions.rows){
			nextMapRow-=this.mapOptions.rows;
			nextAtlasRow++;
			mapChanged=true;
		}
		
		if(nextAtlasColumn>=0 && nextAtlasColumn<this.atlasOptions.columns && nextAtlasRow>=0 && nextAtlasRow<this.atlasOptions.rows){
			var nextCell = this.atlas.columns[nextAtlasColumn].rows[nextAtlasRow].columns[nextMapColumn].rows[nextMapRow];
			var tagon=gameCreatures["tagon"];
			var terrain = gameTerrains[nextCell.terrain];
			if(terrain.passable(tagon,nextCell)){
				var item = gameItems[nextCell.item];
				var itemPassable = item.passable(tagon,nextCell);
				var itemTakeable = item.takeable(tagon,nextCell);
				if(itemPassable || itemTakeable){
					terrain.onenter(tagon,nextCell);
					if(itemPassable){
						item.onenter(tagon,nextCell);
					}
					if(itemTakeable){
						item.ontake(tagon,nextCell);
						nextCell.item="none";
					}
					this.player.atlasColumn=nextAtlasColumn;
					this.player.atlasRow=nextAtlasRow;
					this.player.mapColumn=nextMapColumn;
					this.player.mapRow=nextMapRow;
					if(mapChanged && this.atlas.columns[nextAtlasColumn].rows[nextAtlasRow].city!=null){
						var cityName = this.atlas.columns[nextAtlasColumn].rows[nextAtlasRow].city.name;
						this.atlas.columns[nextAtlasColumn].rows[nextAtlasRow].writeCharacters(this.mapOptions.centerX-Math.floor(cityName.length/2),this.mapOptions.centerY+1,cityName);
					}
				}
			}
		}
		this.showPlayer();
		this.mapUpdater.update(this.atlas.columns[this.player.atlasColumn].rows[this.player.atlasRow]);
		this.draw();
	},
	handleKey:function(key){
		var result=false;
		if(this.player!=null && this.player.alive){
			if(key==37){
				this.controllers[0].movePlayer(-1,0);
				result=true;
			}else if(key==39){
				this.controllers[0].movePlayer(1,0);
				result=true;
			}else if(key==38){
				this.controllers[0].movePlayer(0,-1);
				result=true;
			}else if(key==40){
				this.controllers[0].movePlayer(0,1);
				result=true;
			}
			this.controllers[0].draw();
			this.controllers[0].updatePlayerStats();
		}
		return result;
	}
};
