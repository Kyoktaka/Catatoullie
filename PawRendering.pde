// Reuse the supplied pixel art, preserving its alpha, fur texture and outlines.
PImage[][][] coatedPawParts=new PImage[5][2][3];
PImage[] pawFingers=new PImage[2];
final int[][] pawCoatPalette={
  {0xff6f2a0b,0xffe88929,0xffffc467},
  {0xff142d49,0xff326e9e,0xff8ec3d4},
  {0xff686a69,0xffc8cbc1,0xfffaf4df},
  {0xff0d1118,0xff303944,0xff73808a},
  {0xff425260,0xff9cabb4,0xffe0e9e9}
};
PImage pawPart(int which,int part){
  preparePawSprite(which);if(pawCaps[which]==null)return null;
  if(pawFingers[which]==null)pawFingers[which]=pawCaps[which].get(0,0,260,64);
  PImage source=part==0?pawCaps[which]:part==1?pawForearms[which]:pawFingers[which];
  int coat=constrain(selectedCat,0,4);
  if(coat==0)return source;
  if(coatedPawParts[coat][which][part]==null){
    PImage result=source.get();result.loadPixels();
    for(int i=0;i<result.pixels.length;i++){
      int pixel=result.pixels[i],alpha=pixel>>>24;if(alpha==0)continue;
      int r=pixel>>16&255,g=pixel>>8&255,b=pixel&255;
      if(r<=g+12||r<=b+25)continue;
      float shade=constrain((.2126*r+.7152*g+.0722*b-35)/180,0,1);
      int[] palette=pawCoatPalette[coat];
      int fur=shade<.7?lerpColor(palette[0],palette[1],shade/.7):lerpColor(palette[1],palette[2],(shade-.7)/.3);
      result.pixels[i]=(alpha<<24)|(fur&0xffffff);
    }
    result.updatePixels();coatedPawParts[coat][which][part]=result;
  }
  return coatedPawParts[coat][which][part];
}
// The forearm keeps its fur at natural scale. A short reach stretches it slightly;
// a long reach repeats the fur, mirroring every other copy so the stripes join
// without a seam, instead of smearing one copy along the whole arm.
void drawForearm(PImage arm,float size,float len){
  float top=-len+80*size,span=len-80*size;
  if(span<=arm.height*size*1.2){image(arm,-130*size,top,260*size,span);return;}
  // The last rows of the forearm art are a pale cut edge. Tiles skip them, or
  // two mirrored edges would meet and draw a light stripe across the fur.
  int source=max(1,arm.height-3);float tile=source*size;
  float y=top;int k=0;
  while(y<0&&k<40){
    float h=min(tile,-y);int rows=max(1,min(source,round(h/size)));
    // Each copy overlaps the next by a pixel so no seam line shows between them.
    float drawn=h<tile?h:h+1.5;
    if(k%2==0)image(arm,-130*size,y,260*size,drawn,0,0,arm.width,rows);
    else{pushMatrix();translate(0,y+drawn);scale(1,-1);image(arm,-130*size,0,260*size,drawn,0,source-rows,arm.width,source);popMatrix();}
    y+=h;k++;
  }
}
// The curled toes pass in front of the item; the palm and forearm stay behind it.
void drawPawGripFront(int which,float x,float y,float baseX,float baseY,float size){
  PImage fingers=pawPart(which,2);if(fingers==null)return;
  float angle=atan2(y-baseY,x-baseX)+HALF_PI;
  pushStyle();pushMatrix();translate(x,y);rotate(angle);
  image(fingers,-130*size,-24*size,260*size,42*size);
  popMatrix();popStyle();
}
// Contact follows the opaque edge facing the wrist, rather than crossing the item centre.
float pawContactDistance(PImage art,float w,float h,float dx,float dy,float size){
  float fit=art==null?1:min(w/art.width,h/art.height);
  float aw=art==null?w:art.width*fit,ah=art==null?h:art.height*fit;
  float limit=min(abs(dx)<.001?Float.MAX_VALUE:aw/(2*abs(dx)),abs(dy)<.001?Float.MAX_VALUE:ah/(2*abs(dy)));
  float edge=limit;
  if(art!=null){
    edge=0;
    for(float d=0;d<=limit;d+=2){
      int px=floor(art.width/2.0+dx*d/fit),py=floor(art.height/2.0+dy*d/fit);
      if(px>=0&&py>=0&&px<art.width&&py<art.height&&(art.get(px,py)>>>24)>30)edge=d;
    }
  }
  return max(0,edge-12*size);
}
void drawPawBack(int which,float x,float y,float baseX,float baseY,float size){drawPawBack(which,x,y,baseX,baseY,size,1);}
// squash < 1 flattens the pad toward the wrist and widens it, as if pressing down.
void drawPawBack(int which,float x,float y,float baseX,float baseY,float size,float squash){
  PImage palm=pawPart(which,0),arm=pawPart(which,1);if(palm==null)return;
  float len=max(100,dist(x,y,baseX,baseY));
  pushMatrix();translate(baseX,baseY);rotate(atan2(y-baseY,x-baseX)+HALF_PI);
  drawForearm(arm,size,len);
  if(abs(squash-1)<.002)image(palm,-130*size,-len-65*size,260*size,147*size);
  else{
    // Keep the wrist joint fixed so the forearm never separates from the pad.
    float wrist=-len+82*size,w=260*size/sqrt(squash),h=147*size*squash;
    image(palm,-w/2,wrist-h,w,h);
  }
  popMatrix();
}
void drawHeldPaw(int which,float x,float y,float baseX,float baseY,float size,PImage art,float w,float h,boolean front){
  float len=max(1,dist(x,y,baseX,baseY)),dx=(baseX-x)/len,dy=(baseY-y)/len;
  float contact=pawContactDistance(art,w,h,dx,dy,size),gx=x+dx*contact,gy=y+dy*contact;
  if(front)drawPawGripFront(which,gx,gy,baseX,baseY,size);
  else drawPawBack(which,gx,gy,baseX,baseY,size);
}
// While the paw is being dragged the held item stays under it everywhere, including over
// COLLECT and outside the can. Once released it settles back inside the bin walls.
boolean heldDragging(){return heldItem!=null&&holdingPaw>=0&&activePaw==holdingPaw;}
boolean heldOverCollect(){return heldDragging()&&(overCollect(pawX[holdingPaw],pawY[holdingPaw])||overCollect(mouseX,mouseY));}
// True while a dragged item sits where releasing it would do nothing.
boolean heldOutsideDropZones(){return heldDragging()&&!heldOverCollect()&&!insideTrash(pawX[holdingPaw],pawY[holdingPaw]);}
float heldPawX(){float x=pawX[holdingPaw]+heldOffsetX;return heldDragging()?x:ingredientPlaceX(heldItem,x);}
float heldPawY(){float y=pawY[holdingPaw]+heldOffsetY;return heldDragging()?y:ingredientPlaceY(heldItem,y);}
// A settled (released or rejected) item always returns inside the bin.
void settleHeldPaw(){
  if(heldItem==null||holdingPaw<0)return;
  pawX[holdingPaw]=ingredientPlaceX(heldItem,pawX[holdingPaw]+heldOffsetX);pawY[holdingPaw]=ingredientPlaceY(heldItem,pawY[holdingPaw]+heldOffsetY);heldOffsetX=0;heldOffsetY=0;
}
