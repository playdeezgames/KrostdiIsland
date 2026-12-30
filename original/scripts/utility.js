var Utility={
	randomRange:function(min,max){
		return Math.floor(Math.random()*(max-min+1))+min;
	},
	randomArray:function(array){
		return array[this.randomRange(0,array.length-1)];
	},
	randomGenerator:function(generator){
		var total = 0;
		for(var i in generator){
			total+=generator[i];
		}
		total = this.randomRange(0,total-1);
		for(var i in generator){
			if(total>=generator[i]){
				total-=generator[i];
			}else{
				return i;
			}
		}
	},
	duplicateArray:function(array){
		var result=[];
		for(var index=0;index<array.length;++index){
			result.push(array[index]);
		}
		return result;
	},
	counterToHHMM:function(value){
		var hours=Math.floor(value / 60).toString();
		if(hours.length<2) hours="0"+hours;
		var minutes=(value % 60).toString();
		if(minutes.length<2) minutes="0"+minutes;
		return hours+":"+minutes;
	}
};