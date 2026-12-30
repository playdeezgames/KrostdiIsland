var oppositeColors={
	"crimson":"turquoise",
	"copper":"azure",
	"gold":"amethyst",
	"jade":"silver",
	"turquoise":"crimson",
	"azure":"copper",
	"amethyst":"gold",
	"silver":"jade"
};
var ItemPositions = [
	{x: 2,y: 2},
	{x: 4,y: 2},
	{x: 6,y: 2},
	{x: 8,y: 2},
	{x:10,y: 2},
	{x:12,y: 2},
	{x: 2,y: 4},
	{x: 4,y: 4},
	{x: 6,y: 4},
	{x: 8,y: 4},
	{x:10,y: 4},
	{x:12,y: 4},
	{x: 2,y: 6},
	{x: 4,y: 6},
	{x: 6,y: 6},
	{x: 8,y: 6},
	{x:10,y: 6},
	{x:12,y: 6},
	{x: 2,y: 8},
	{x: 4,y: 8},
	{x: 6,y: 8},
	{x: 8,y: 8},
	{x:10,y: 8},
	{x:12,y: 8},
	{x: 2,y:10},
	{x: 4,y:10},
	{x: 6,y:10},
	{x: 8,y:10},
	{x:10,y:10},
	{x:12,y:10},
	{x: 2,y:12},
	{x: 4,y:12},
	{x: 6,y:12},
	{x: 8,y:12},
	{x:10,y:12},
	{x:12,y:12}];
function ShopController(game,shop){
	this.game=game;
	this.shop=shop;
	this.mapRenderer = this.game.mapRenderer;
	this.map= new Map(game.mapOptions.columns,game.mapOptions.rows,{terrain:"blank",item:"none",creature:"none",effect:"none"});
	this.rebuildMap = function(){
		this.map= new Map(game.mapOptions.columns,game.mapOptions.rows,{terrain:"blank",item:"none",creature:"none",effect:"none"});
		for(var column=0;column<this.map.width();++column){
			this.map.columns[column].rows[0].terrain=this.shop.color+"brick";
			this.map.columns[column].rows[this.map.height()-1].terrain=this.shop.color+"brick";
		}
		for(var row=0;row<this.map.width();++row){
			this.map.columns[0].rows[row].terrain=this.shop.color+"brick";
			this.map.columns[this.map.height()-1].rows[row].terrain=this.shop.color+"brick";
		}
		this.map.writeCharacters(game.mapOptions.centerX-Math.floor(this.shop.title.length/2),0,this.shop.title,this.shop.color,"inverted");
	};
	this.sellRoom=function(){
		this.room = "sell";
		this.playerX=1;
		this.playerY=1;
		this.rebuildMap();

		this.map.writeCharacters(4,1,"Which?",oppositeColors[this.shop.color]);

		//cancel
		this.map.writeCharacters(1,this.map.height()-2,"Cancel",oppositeColors[this.shop.color]);
		this.map.columns[0].rows[this.map.height()-2].character="normal"+oppositeColors[this.shop.color]+"left";
		this.map.columns[0].rows[this.map.height()-2].terrain="blank";
		
		var position = 0;
		for(var itemIndex = 0;itemIndex<this.shop.items.length;++itemIndex){
			var item = this.shop.items[itemIndex];
			if(this.game.player[this.shop.inventoryType][item.item] || 0 > 0) {
				var x = ItemPositions[position].x;
				var y = ItemPositions[position].y;
				++position;
				this.map.columns[x].rows[y].item = item.item;
			}
		}
	};
	this.buyRoom=function(){
		this.room = "buy";
		this.playerX=1;
		this.playerY=1;
		this.rebuildMap();

		this.map.writeCharacters(4,1,"Which?",oppositeColors[this.shop.color]);

		//cancel
		this.map.writeCharacters(1,this.map.height()-2,"Cancel",oppositeColors[this.shop.color]);
		this.map.columns[0].rows[this.map.height()-2].character="normal"+oppositeColors[this.shop.color]+"left";
		this.map.columns[0].rows[this.map.height()-2].terrain="blank";
		
		var position = 0;
		for(var itemIndex = 0;itemIndex<this.shop.items.length;++itemIndex){
			var item = this.shop.items[itemIndex];
			if(this.game.player.money>=this.getBuyPrice(itemIndex,1)){
				var x = ItemPositions[position].x;
				var y = ItemPositions[position].y;
				++position;
				this.map.columns[x].rows[y].item = item.item;
			}
		}
	};
	this.sellQuantity=function(itemName){
		this.room = "sellQuantity";
		this.itemName = itemName;
		this.playerX=1;
		this.playerY=1;
		this.rebuildMap();

		this.map.writeCharacters(3,1,"How Many?",oppositeColors[this.shop.color]);
		
		var amount = this.game.player[this.shop.inventoryType][this.itemName];
		if(amount>ItemPositions.length){
			amount = ItemPositions.length;
		}
		for(var index=0;index<amount;++index){
			var x = ItemPositions[index].x;
			var y = ItemPositions[index].y;
			this.map.columns[x].rows[y].item = this.itemName;
		}

		this.map.writeCharacters(1,this.map.height()-2,"None",oppositeColors[this.shop.color]);
		this.map.columns[0].rows[this.map.height()-2].character="normal"+oppositeColors[this.shop.color]+"left";
		this.map.columns[0].rows[this.map.height()-2].terrain="blank";

		this.map.writeCharacters(this.map.width()-5,this.map.height()-2,"Sell",oppositeColors[this.shop.color]);
		this.map.columns[this.map.width()-1].rows[this.map.height()-2].character="normal"+oppositeColors[this.shop.color]+"right";
		this.map.columns[this.map.width()-1].rows[this.map.height()-2].terrain="blank";

	};
	this.itemIndexFromItemName = function (itemName){
		for(var index=0;index<this.shop.items.length;++index){
			if(this.shop.items[index].item==itemName){
				return index;
			}
		}
		return null;
	};
	this.buyQuantity=function(itemName){
		this.room = "buyQuantity";
		this.itemName = itemName;
		this.playerX=1;
		this.playerY=1;
		this.rebuildMap();

		this.map.writeCharacters(3,1,"How Many?",oppositeColors[this.shop.color]);
		
		var amount = 1;
		while(amount<ItemPositions.length && (this.game.player.money>=this.getBuyPrice(this.itemIndexFromItemName(itemName),amount+1))){
			++amount;
		}
		
		for(var index=0;index<amount;++index){
			var x = ItemPositions[index].x;
			var y = ItemPositions[index].y;
			this.map.columns[x].rows[y].item = this.itemName;
		}

		this.map.writeCharacters(1,this.map.height()-2,"None",oppositeColors[this.shop.color]);
		this.map.columns[0].rows[this.map.height()-2].character="normal"+oppositeColors[this.shop.color]+"left";
		this.map.columns[0].rows[this.map.height()-2].terrain="blank";

		this.map.writeCharacters(this.map.width()-4,this.map.height()-2,"Buy",oppositeColors[this.shop.color]);
		this.map.columns[this.map.width()-1].rows[this.map.height()-2].character="normal"+oppositeColors[this.shop.color]+"right";
		this.map.columns[this.map.width()-1].rows[this.map.height()-2].terrain="blank";

	};
	this.getBuyPrice=function(index,count){
		var shopItem = this.shop.items[index];
		return count*Math.ceil(shopItem.price*(shopItem.demand+count)/(shopItem.supply));
	};
	this.getSellPrice=function(index,count){
		var shopItem = this.shop.items[index];
		return count*Math.floor(shopItem.price*(shopItem.demand)/(shopItem.supply+count)*(shopItem.pawnMultiplier));
	};
	this.firstRoom=function(){
		this.room = "first";
		this.playerX=1;
		this.playerY=1;
		this.rebuildMap();
		//leave
		this.map.writeCharacters(5,this.map.height()-2,"Leave",oppositeColors[this.shop.color]);
		this.map.columns[game.mapOptions.centerX].rows[this.map.height()-1].character="normal"+oppositeColors[this.shop.color]+"down";
		this.map.columns[game.mapOptions.centerX].rows[this.map.height()-1].terrain="blank";
		//buy
		var player = this.game.player;
		var canBuy=false;
		for(var index=0;index<this.shop.items.length && !canBuy;++index){
			var shopItem = this.shop.items[index];
			if(player.money>=this.getBuyPrice(index,1)){
				canBuy=true;
			}
		}
		if(canBuy){
			this.map.writeCharacters(1,game.mapOptions.centerY,"Buy",oppositeColors[this.shop.color]);
			this.map.columns[0].rows[game.mapOptions.centerX].character="normal"+oppositeColors[this.shop.color]+"left";
			this.map.columns[0].rows[game.mapOptions.centerX].terrain="blank";
		}
		//sell
		var canSell=false;
		for(var index=0;index<this.shop.items.length && !canSell;++index){
			var shopItem = this.shop.items[index];
			if(player[this.shop.inventoryType][shopItem.item]>0){
				canSell=true;
			}
		}
		if(canSell){
			this.map.writeCharacters(this.map.width()-5,game.mapOptions.centerX,"Sell",oppositeColors[this.shop.color]);
			this.map.columns[this.map.width()-1].rows[game.mapOptions.centerX].character="normal"+oppositeColors[this.shop.color]+"right";
			this.map.columns[this.map.width()-1].rows[game.mapOptions.centerX].terrain="blank";
		}
	};
	this.firstRoom();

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
	this.finishSale=function(){
		var count = 0;
		for(var position = 0;position<ItemPositions.length;++position){
			var x = ItemPositions[position].x;
			var y = ItemPositions[position].y;
			if(this.map.columns[x].rows[y].effect!="none"){
				count++;
			}
		}
		var itemIndex = null;
		for(var index=0;index<this.shop.items.length;++index){
			if(this.shop.items[index].item==this.itemName){
				itemIndex=index;
				break;
			}
		}
		this.game.player.money+=this.getSellPrice(itemIndex,count);
		this.shop.items[index].supply+=count;
		this.game.player[this.shop.inventoryType][this.itemName]-=count;
	};
	this.finishPurchase=function(){
		var count = 0;
		for(var position = 0;position<ItemPositions.length;++position){
			var x = ItemPositions[position].x;
			var y = ItemPositions[position].y;
			if(this.map.columns[x].rows[y].effect!="none"){
				count++;
			}
		}
		var itemIndex = null;
		for(var index=0;index<this.shop.items.length;++index){
			if(this.shop.items[index].item==this.itemName){
				itemIndex=index;
				break;
			}
		}
		this.game.player.money-=this.getBuyPrice(itemIndex,count);
		this.shop.items[index].demand+=count;
		this.game.player[this.shop.inventoryType][this.itemName]=(this.game.player[this.shop.inventoryType][this.itemName] || 0) + count;
	};
	this.movePlayer=function(deltaX,deltaY){
		var nextX=this.playerX+deltaX;
		var nextY=this.playerY+deltaY;
		if(nextX<0 || nextY<0 || nextX>=this.map.width() || nextY>=this.map.height()){
			if(nextY>=this.map.height()){
				if(this.room=="first"){
					this.game.popController();//leave
				}else{
					this.game.popController();
				}
			} else if (nextX>=this.map.width()){
				if(this.room=="first"){
					this.sellRoom();//sell
				}else if(this.room=="sellQuantity"){
					this.finishSale();
					this.game.popController();
				}else if(this.room=="buyQuantity"){
					this.finishPurchase();
					this.game.popController();
				}else{
					this.game.popController();
				}
			} else if (nextX<0){
				if(this.room=="first"){
					this.buyRoom();//buy
				}else{
					this.game.popController();
				}
			}
			return;
		}else{
			var terrainName = this.map.columns[nextX].rows[nextY].terrain;
			var terrain = gameTerrains[terrainName];
			if(terrain.passable(gameCreatures.tagon,this.map.columns[this.playerX].rows[this.playerY])){
				var itemName=this.map.columns[nextX].rows[nextY].item;
				var item = gameItems[itemName];
				if(item.passable(gameCreatures.tagon,this.map.columns[nextX].rows[nextY])){
					terrain.onenter(gameCreatures.tagon,this.map.columns[nextX].rows[nextY]);
					item.onenter(gameCreatures.tagon,this.map.columns[nextX].rows[nextY]);
					this.playerX=nextX;
					this.playerY=nextY;
				}else if(item.takeable(gameCreatures.tagon,this.map.columns[nextX].rows[nextY])){
					if(this.room=="sell"){
						this.sellQuantity(itemName);
					}else if(this.room=="buy"){
						this.buyQuantity(itemName);
					}else if(this.room=="sellQuantity" || this.room=="buyQuantity"){
						if(this.map.columns[nextX].rows[nextY].effect=="none"){
							this.map.columns[nextX].rows[nextY].effect=oppositeColors[this.shop.color]+"box";
						}else{
							this.map.columns[nextX].rows[nextY].effect="none";
						}
					}
				}
			}
		}
	};
}