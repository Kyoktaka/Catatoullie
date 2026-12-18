// Supplied ingredient PNGs retain their alpha and illustrated depth.
PImage[] foodArt=new PImage[0];
int foodMission=-1;
final float ITEM_SIZE=174;
void ensureFoodArt(int mission){
  if(mission<0||mission>=GameModel.RECIPES.length||mission==foodMission)return;
  foodMission=mission;foodArt=new PImage[GameModel.RECIPES[mission].length];
  try{
    JSONArray paths=loadJSONArray(dataPath("ingredient-assets.json")).getJSONArray(mission);
    for(int i=0;i<min(foodArt.length,paths.size());i++){
      PImage art=sprite(paths.getString(i));
      if(art!=null&&max(art.width,art.height)>320){float scale=320.0/max(art.width,art.height);art.resize(max(1,round(art.width*scale)),max(1,round(art.height*scale)));}
      foodArt[i]=art;
    }
  }catch(Exception unavailable){println("Ingredient art unavailable: "+unavailable.getMessage());notifyPlayer("Ingredient art unavailable. Check the data folder.");}
}
void ingredientArt(GameModel.Item item,float cx,float cy,float size){
  if(item==null)return;
  PImage art=ingredientImage(item);
  pushStyle();noStroke();fill(0,50);ellipse(cx+3,cy+size*.36,size*.78,size*.19);
  containImage(art,cx-size/2,cy-size/2,size,size);popStyle();
}
PImage ingredientImage(GameModel.Item item){
  if(item==null)return null;
  PImage art=null;
  if(item.required){
    ensureFoodArt(model.missionIndex);int index=item.id-model.missionIndex*100;
    if(index>=0&&index<foodArt.length)art=foodArt[index];
  }else art=item.name.equals("Banana Peel")?bananaImg:item.name.equals("Fish Bones")?bonesImg:bottleImg;
  return art;
}
float ingredientWidth(GameModel.Item item){PImage art=ingredientImage(item);return art==null?ITEM_SIZE:ITEM_SIZE*art.width/(float)max(art.width,art.height);}
float ingredientHeight(GameModel.Item item){PImage art=ingredientImage(item);return art==null?ITEM_SIZE:ITEM_SIZE*art.height/(float)max(art.width,art.height);}
float ingredientPlaceX(GameModel.Item item,float x){
  float half=max(ingredientWidth(item)/2,ITEM_SIZE*.39+3);
  return constrain(x,TRASH_LEFT+half,TRASH_RIGHT-half);
}
float ingredientPlaceY(GameModel.Item item,float y){
  return constrain(y,TRASH_TOP+ingredientHeight(item)/2,TRASH_BOTTOM-max(ingredientHeight(item)/2,ITEM_SIZE*.455));
}
boolean ingredientHit(GameModel.Item item,float cx,float cy,float x,float y){
  PImage art=ingredientImage(item);if(art==null)return abs(x-cx)<ITEM_SIZE/2&&abs(y-cy)<ITEM_SIZE/2;
  float scale=ITEM_SIZE/(float)max(art.width,art.height);
  int px=floor((x-cx)/scale+art.width/2.0),py=floor((y-cy)/scale+art.height/2.0);
  return px>=0&&py>=0&&px<art.width&&py<art.height&&(art.get(px,py)>>>24)>30;
}
