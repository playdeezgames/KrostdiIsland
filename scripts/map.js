function MapCell(column,row,defaults){
	this.column=column;
	this.row=row;
	for(var i in defaults){
		this[i]=defaults[i];
	}
}
function MapColumn(column,rows,defaults){
	this.rows=[];
	while(this.rows.length<rows){
		this.rows.push(new MapCell(column,this.rows.length,defaults));
	}
}
function Map(columns,rows,defaults){
	this.columns=[];
	while(this.columns.length<columns){
		this.columns.push(new MapColumn(this.columns.length,rows,defaults));
	}
	this.width=function(){
		return this.columns.length;
	};
	this.height=function(){
		return this.columns[0].rows.length;
	};
	this.clearCharacters=function(){
		for(var column=0;column<this.columns.length;++column){
			for(var row=0;row<this.columns[0].rows.length;++row){
				this.columns[column].rows[row].character=null;
			}
		}
	};
	this.writeCharacters=function(x,y,text,color,style){
		color=color || "silver";
		style=style || "normal";
		var characters = text.split("");
		for(var index=0;index<characters.length;++index){
			if(x>=0 && y>=0 && x<this.width() && y<this.height()){
				this.columns[x].rows[y].character=style+color+characters[index].toLowerCase();
				++x;
			}else{
				return;
			}
		}
	};
}