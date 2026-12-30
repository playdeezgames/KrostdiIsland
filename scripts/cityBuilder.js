function CityBuilder(){
	this.pathTable=[
		[//0
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//1
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["path","path","path","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//2
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//3
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["path","path","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//4
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","path","path","path"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//5
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["path","path","path","path","path"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//6
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","path","path","path"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//7
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["path","path","path","path","path"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//8
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//9
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["path","path","path","grass","grass"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//10
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//11
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["path","path","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//12
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","path","path"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//13
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["path","path","path","path","path"],
			["grass","grass","grass","grass","grass"],
			["grass","grass","grass","grass","grass"]
		],
		[//14
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","path","path"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		],
		[//15
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"],
			["path","path","path","path","path"],
			["grass","grass","path","grass","grass"],
			["grass","grass","path","grass","grass"]
		]
	];
	this.buildCity=function(name,color,flags,mapOptions,shop){
		var city={};
		city.name=name;
		city.color=color;
		city.map = new Map(mapOptions.columns,mapOptions.rows,{terrain:"grass",item:"none",creature:"none",effect:"none"});
		
		var houseColors=["crimson","copper","gold","jade","turquoise","amethyst","azure","silver"];
		var directions = new Directions();
		var maze=null;
		do{
			maze=new Maze(3,3,directions);
			var mazeGenerator = new MazeGenerator(directions);
			mazeGenerator.generate(maze);
		}while(maze.flagify()[1][1]==15);
		var mazeFlags=maze.flagify();
		switch(flags){
			case 1:
				mazeFlags[1][0]+=1;
				break;
			case 2:
				mazeFlags[2][1]+=2;
				break;
			case 4:
				mazeFlags[1][2]+=4;
				break;
			case 8:
				mazeFlags[0][1]+=8;
				break;
		}
		var houses=[];
		for(var column=0;column<3;++column){
			for(var row=0;row<3;++row){
				for(var x=0;x<5;++x){
					for(var y=0;y<5;++y){
						var mapX=column*5+x;
						var mapY=row*5+y;
						city.map.columns[mapX].rows[mapY].terrain=this.pathTable[mazeFlags[column][row]][x][y];
					}
				}
				var signDeltas={
					"1":{x:-1,y:0},
					"2":{x:0,y:-1},
					"4":{x:1,y:0},
					"8":{x:0,y:1},
				};
				switch(mazeFlags[column][row]){
				case 1:
				case 2:
				case 4:
				case 8:
					var houseX=column*5+2;
					var houseY=row*5+2;
					var cell = city.map.columns[houseX].rows[houseY];
					var index = Utility.randomRange(0,houseColors.length-1);
					var houseColor = houseColors[index];
					houseColors.splice(index,1);
					cell.item=houseColor+"house";
					cell.house={
						color:houseColor
					};
					var signX=houseX+signDeltas[mazeFlags[column][row]].x;
					var signY=houseY+signDeltas[mazeFlags[column][row]].y;
					var signCell=city.map.columns[signX].rows[signY];
					signCell.item=houseColor+"sign";
					houses.push({
						houseX:houseX,
						houseY:houseY,
						signX:signX,
						signY:signY
					});
					break;
				}
			}
		}
		var shopIndex=Utility.randomRange(0,houses.length-1);
		var house=houses[shopIndex];
		houses.splice(shopIndex,1);
		city.map.columns[house.signX].rows[house.signY].effect=shop.effect;
		city.map.columns[house.houseX].rows[house.houseY].shop=shop.generate(color);
		
		for(var index=0;index<houses.length;++index){
			city.map.columns[houses[index].signX].rows[houses[index].signY].effect="quest";
		}
		
		for(var column=0;column<city.map.width();++column){
			city.map.columns[column].rows[0].terrain=color+"brick";
			city.map.columns[column].rows[city.map.height()-1].terrain=color+"brick";
		}
		for(var row=0;row<city.map.width();++row){
			city.map.columns[0].rows[row].terrain=color+"brick";
			city.map.columns[city.map.height()-1].rows[row].terrain=color+"brick";
		}
		if(flags!=1){
			city.map.writeCharacters(mapOptions.centerX-Math.floor(city.name.length/2),0,city.name,color);
		}else{
			city.map.writeCharacters(mapOptions.centerX-Math.floor(city.name.length/2),city.map.height()-1,city.name,color);
		}
		switch(flags){
		case 1:
			city.map.columns[mapOptions.centerX].rows[0].terrain="path";
			city.playerX=mapOptions.centerX;
			city.playerY=0;
			break;
		case 2:
			city.map.columns[city.map.width()-1].rows[mapOptions.centerY].terrain="path";
			city.playerX=city.map.width()-1;
			city.playerY=mapOptions.centerY;
			break;
		case 4:
			city.map.columns[mapOptions.centerX].rows[city.map.height()-1].terrain="path";
			city.playerX=mapOptions.centerX;
			city.playerY=city.map.height()-1;
			break;
		case 8:
			city.map.columns[0].rows[mapOptions.centerY].terrain="path";
			city.playerX=0;
			city.playerY=mapOptions.centerY;
			break;
		}
		return city;
	}
}