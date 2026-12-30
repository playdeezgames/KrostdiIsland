function ImageManager(context,images,callback){
	this.context=context;
	this.callback=callback;
	this.images={};
	this.imagesLeft=0;
	for(var i in images){
		this.imagesLeft++;
	}
	for(var i in images){
		var image = new Image();
		var self=this;
		image.index=i;
		image.onload=function(){
			self.images[this.index]=this;
			delete this.index;
			self.imagesLeft--;
			if(self.imagesLeft<1){
				self.callback();
			}
		}
		image.src=images[i];
	}
}