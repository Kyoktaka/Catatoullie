// Clear only near-black pixels connected to the outer matte. Enclosed eyes,
// mouth and fur markings remain intact. Runs once per cached sprite load.
PImage mealCatSprite(String path){
  PImage src=asset(path);if(src==null)return null;
  src.loadPixels();src.format=ARGB;
  int w=src.width,h=src.height,head=0,tail=0;
  boolean[] visited=new boolean[w*h];int[] queue=new int[w*h];
  for(int x=0;x<w;x++){
    tail=queueMealMatte(x,src.pixels,visited,queue,tail);
    tail=queueMealMatte((h-1)*w+x,src.pixels,visited,queue,tail);
  }
  for(int y=1;y<h-1;y++){
    tail=queueMealMatte(y*w,src.pixels,visited,queue,tail);
    tail=queueMealMatte(y*w+w-1,src.pixels,visited,queue,tail);
  }
  while(head<tail){
    int i=queue[head++],x=i%w;
    if(x>0)tail=queueMealMatte(i-1,src.pixels,visited,queue,tail);
    if(x<w-1)tail=queueMealMatte(i+1,src.pixels,visited,queue,tail);
    if(i>=w)tail=queueMealMatte(i-w,src.pixels,visited,queue,tail);
    if(i<w*(h-1))tail=queueMealMatte(i+w,src.pixels,visited,queue,tail);
  }
  for(int i=0;i<w*h;i++)if(visited[i])src.pixels[i]=0;
  src.updatePixels();return trimSprite(src);
}
PImage mealCoatImage(int pose){
  int coat=constrain(selectedCat,0,4);
  if(mealCoatImages[coat][pose]!=null)return mealCoatImages[coat][pose];
  PImage source=mealCoatImages[0][pose];if(source==null)return null;
  PImage result=source.get();result.loadPixels();
  for(int i=0;i<result.pixels.length;i++){
    int p=result.pixels[i],alpha=p>>>24;if(alpha<=30)continue;
    int r=p>>16&255,g=p>>8&255,b=p&255;
    if(r<=g+7||g<=b+max(4,g/5)||r<45||g<14)continue;
    int nr=r,ng=g,nb=b;
    if(coat==1){nr=20+g*2/5;ng=26+g*7/10;nb=48+g*9/10;}
    else if(coat==2){nr=87+g*87/100;ng=88+g*87/100;nb=89+g*87/100;}
    else if(coat==3){nr=14+g/3;ng=15+g/3;nb=17+g/3;}
    else if(coat==4){nr=55+g*83/100;ng=58+g*83/100;nb=64+g*83/100;}
    result.pixels[i]=(alpha<<24)|(min(255,nr)<<16)|(min(255,ng)<<8)|min(255,nb);
  }
  result.updatePixels();mealCoatImages[coat][pose]=result;return result;
}
int queueMealMatte(int i,int[] pixels,boolean[] visited,int[] queue,int tail){
  int p=pixels[i];
  if(!visited[i]&&(isWhiteMatte(p)||((p>>16&255)<24&&(p>>8&255)<24&&(p&255)<24))){
    visited[i]=true;queue[tail++]=i;
  }
  return tail;
}
