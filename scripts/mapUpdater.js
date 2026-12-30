function MapUpdater(game,terrains,items,creatures,effects){
	this.game=game;
	this.terrains=terrains;
	this.items=items;
	this.creatures=creatures;
	this.effects=effects;	
	this.update=function(map){
		for(var column=0;column<map.columns.length;++column){
			for(var row=0;row<map.columns[column].rows.length;++row){
				var cell = map.columns[column].rows[row];
				var terrain = this.terrains[cell.terrain];
				if(terrain.onupdate!=null){
					terrain.onupdate(this.game,cell);
				}
				var item = this.items[cell.item];
				if(item.onupdate!=null){
					item.onupdate(this.game,cell);
				}
				var effect = this.effects[cell.effect];
				if(effect.onupdate!=null){
					effect.onupdate(this.game,cell);
				}
				var creature = this.creatures[cell.creature];
				if(creature.onupdate!=null){
					creature.onupdate(this.game,cell);
				}
			}
		}
	};
}